#!/usr/bin/env python3
"""
Imports Goa Mandrem voter roll (`1 - MANDREM.xlsx`) into Supabase via chunked,
timeout-proof `service_role` RPCs:
  1. admin_clear_voters_chunk (3,000 rows/call)
  2. admin_start_tenant_import + admin_bulk_stage_voters (500 rows/batch)
  3. admin_apply_staged_chunk (1,500 rows/call)
  4. admin_rebuild_tenant_group_summaries + admin_rebuild_tenant_duplicates
  5. admin_finalize_replaced_roll (booth stats, dashboard stats, rename, READY)

Usage:
  python scripts/import_goa_mandrem.py            # dry-run validation & mapping preview
  python scripts/import_goa_mandrem.py --apply    # replace tenant roll in Supabase
"""

import argparse
import datetime
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

import openpyxl

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_XLSX = os.path.join(ROOT_DIR, "1 - MANDREM.xlsx")
ENV_PATH = os.path.join(ROOT_DIR, ".env")
DEFAULT_TENANT_ID = "00000000-0000-4000-8000-000000000001"
STAGE_BATCH_SIZE = 500
APPLY_CHUNK_SIZE = 400
CLEAR_CHUNK_SIZE = 2000


def load_env(path: str) -> None:
    if not os.path.exists(path):
        return
    with open(path, "r", encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            k = k.strip()
            v = v.strip().strip('"').strip("'")
            os.environ.setdefault(k, v)


def clean_text(val) -> str | None:
    if val is None:
        return None
    if isinstance(val, float) and val.is_integer():
        return str(int(val))
    s = re.sub(r"\s+", " ", str(val)).strip()
    if not s or s.lower() in ("null", "none"):
        return None
    return s


def clean_int(val) -> int | None:
    if val is None:
        return None
    if isinstance(val, int):
        return val
    if isinstance(val, float):
        return int(round(val))
    s = clean_text(val)
    if not s:
        return None
    try:
        return int(float(s))
    except ValueError:
        return None


def clean_birthday(val) -> str | None:
    if isinstance(val, (datetime.datetime, datetime.date)):
        return None if val.year <= 1900 else val.strftime("%Y-%m-%d")
    s = clean_text(val)
    if not s or s.startswith("1900-01-01"):
        return None
    for fmt in ("%Y-%m-%d", "%d/%m/%Y", "%d-%m-%Y"):
        try:
            dt = datetime.datetime.strptime(s[:10], fmt)
            return None if dt.year <= 1900 else dt.strftime("%Y-%m-%d")
        except ValueError:
            pass
    return None


def split_first_last(full_name: str | None) -> tuple[str | None, str | None]:
    if not full_name:
        return None, None
    parts = [p for p in full_name.strip().split(" ") if p]
    if not parts:
        return None, None
    if len(parts) == 1:
        return parts[0], parts[0]
    return parts[0], parts[-1]


def build_address(section: str | None, village: str | None) -> str | None:
    if section and village:
        if village.lower() in section.lower():
            return section
        return f"{section}, {village}"
    return section or village


def map_mandrem_row(raw: dict[str, object]) -> dict | None:
    epic = clean_text(raw.get("Epic Number"))
    if not epic:
        return None

    name_en = clean_text(raw.get("Name"))
    name_l1 = clean_text(raw.get("Name (Translated)")) or name_en
    rel_en = clean_text(raw.get("Relative Name"))
    rel_l1 = clean_text(raw.get("Relative Name (Translated)")) or rel_en

    first_en, last_en = split_first_last(name_en)
    first_mr, last_mr = split_first_last(name_l1)

    section_en = clean_text(raw.get("Section Name"))
    section_mr = clean_text(raw.get("Section Name (Translated)")) or section_en
    village = clean_text(raw.get("Main Town/Village"))
    addr_en = build_address(section_en, village)
    addr_mr = section_mr or addr_en

    booth_en = clean_text(raw.get("Polling Station Address")) or clean_text(
        raw.get("Polling Station Name")
    )
    booth_mr = (
        clean_text(raw.get("Polling Station Address (Translated)"))
        or clean_text(raw.get("Polling Station Name (Translated)"))
        or booth_en
    )

    section_no = None
    if section_en and "-" in section_en:
        prefix = section_en.split("-", 1)[0].strip()
        if prefix.isdigit():
            section_no = prefix

    mobile = clean_text(raw.get("Mobile Number"))
    if mobile:
        mobile = re.sub(r"[^\d+]", "", mobile) or None

    return {
        "epic_number": epic.upper(),
        "slnoinpart": clean_int(raw.get("S.No")),
        "applicant_full_name": name_l1,
        "applicant_full_name_l1": name_en,
        "applicant_first_name": first_mr,
        "applicant_first_name_l1": first_en,
        "applicant_last_name": last_mr,
        "applicant_last_name_l1": last_en,
        "relation_full_name": rel_l1,
        "relation_full_name_l1": rel_en,
        "relation_type": clean_text(raw.get("Relation Type")),
        "house_number": clean_text(raw.get("House Number")),
        "age": clean_int(raw.get("Age")),
        "gender": clean_text(raw.get("Gender")),
        "v_address": addr_mr,
        "v_address_l1": addr_en,
        "booth_address": booth_mr,
        "booth_address_l1": booth_en,
        "part_no": clean_text(raw.get("Part Number")),
        "ac_no": clean_text(raw.get("AC No")),
        "section_no": section_no,
        "mobile_number": mobile,
        "birthday": clean_birthday(raw.get("DOB")),
    }


def load_rows_from_xlsx(xlsx_path: str) -> list[dict]:
    wb = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=True)
    ws = wb[wb.sheetnames[0]]
    row_iter = ws.iter_rows(values_only=True)
    headers = [clean_text(h) or f"col_{i}" for i, h in enumerate(next(row_iter))]

    mapped: list[dict] = []
    seen_epics: set[str] = set()
    for values in row_iter:
        if not any(values):
            continue
        raw = dict(zip(headers, values))
        rec = map_mandrem_row(raw)
        if not rec:
            continue
        ep = rec["epic_number"]
        if ep in seen_epics:
            continue
        seen_epics.add(ep)
        mapped.append(rec)
    return mapped


def call_rpc(base_url: str, service_key: str, fn: str, params: dict, retries: int = 3):
    url = f"{base_url}/rest/v1/rpc/{fn}"
    body = json.dumps(params, ensure_ascii=False).encode("utf-8")
    for attempt in range(retries):
        req = urllib.request.Request(
            url,
            data=body,
            headers={
                "apikey": service_key,
                "Authorization": f"Bearer {service_key}",
                "Content-Type": "application/json",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                raw = resp.read().decode("utf-8")
                return json.loads(raw) if raw else None
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")
            if attempt < retries - 1 and e.code in (500, 502, 503, 504):
                time.sleep(1.5 * (attempt + 1))
                continue
            raise RuntimeError(f"RPC {fn} failed (HTTP {e.code}): {err_body}") from e


def main() -> None:
    parser = argparse.ArgumentParser(description="Import Goa Mandrem voter roll.")
    parser.add_argument("--xlsx", default=DEFAULT_XLSX, help="Path to Mandrem .xlsx")
    parser.add_argument("--tenant-id", default=DEFAULT_TENANT_ID, help="Target tenant UUID")
    parser.add_argument("--tenant-name", default="AC 1 - Mandrem (Goa)", help="Tenant display name")
    parser.add_argument("--keep-tenant-name", action="store_true", help="Keep existing tenant name")
    parser.add_argument("--skip-clear", action="store_true", help="Skip clearing existing rows (resume mode)")
    parser.add_argument("--start-index", type=int, default=0, help="0-based row offset to resume staging/applying from")
    parser.add_argument("--apply-chunk-size", type=int, default=APPLY_CHUNK_SIZE, help="Rows per apply RPC chunk")
    parser.add_argument("--apply", action="store_true", help="Replace DB rows")
    args = parser.parse_args()

    print(f"Reading {args.xlsx} ...")
    rows = load_rows_from_xlsx(args.xlsx)
    print(f"Parsed {len(rows)} unique voter records.")
    if rows:
        print("Sample mapped record #1:")
        print(json.dumps(rows[0], ensure_ascii=False, indent=2))

    if not args.apply:
        print("\nDry-run complete. Re-run with --apply after running "
              "supabase/migrations/20261223_01_goa_mandrem_replace_rpc.sql in SQL Editor.")
        return

    load_env(ENV_PATH)
    base_url = os.environ.get("VITE_SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    if not base_url or not service_key:
        print("Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env", file=sys.stderr)
        sys.exit(1)

    if args.skip_clear:
        print(f"\n1/5 Skipping clear (--skip-clear), keeping already-inserted rows.")
    else:
        print(f"\n1/5 Clearing previous voters for tenant {args.tenant_id} in chunks...")
        total_deleted = 0
        while True:
            deleted = call_rpc(base_url, service_key, "admin_clear_voters_chunk", {
                "p_tenant_id": args.tenant_id,
                "p_limit": CLEAR_CHUNK_SIZE,
            }) or 0
            total_deleted += deleted
            print(f"  Cleared {total_deleted} old rows...", flush=True)
            if deleted == 0:
                break

    work_rows = rows[args.start_index :]
    print(f"\n2/5 Starting import job & staging {len(work_rows)} Mandrem Goa rows (from index {args.start_index})...")
    job_id = call_rpc(base_url, service_key, "admin_start_tenant_import", {
        "p_tenant_id": args.tenant_id,
    })
    print(f"  Import job ID: {job_id}")

    staged = 0
    try:
        for i in range(0, len(work_rows), STAGE_BATCH_SIZE):
            chunk = work_rows[i : i + STAGE_BATCH_SIZE]
            call_rpc(base_url, service_key, "admin_bulk_stage_voters", {
                "p_job_id": job_id,
                "p_tenant_id": args.tenant_id,
                "p_rows": chunk,
            })
            staged += len(chunk)
            if staged % 5000 == 0 or staged == len(work_rows):
                print(f"  Staged {staged}/{len(work_rows)}", flush=True)

        print(f"\n3/5 Applying staged Goa rows into public.voters in {args.apply_chunk_size}-row chunks...")
        applied_total = 0
        for start in range(1, len(work_rows) + 1, args.apply_chunk_size):
            end = min(start + args.apply_chunk_size - 1, len(work_rows))
            applied = call_rpc(base_url, service_key, "admin_apply_staged_chunk", {
                "p_job_id": job_id,
                "p_tenant_id": args.tenant_id,
                "p_start_row": start,
                "p_end_row": end,
            }) or 0
            applied_total += applied
            print(f"  Inserted rows {start}..{end} (total in run: {applied_total})", flush=True)

        print("\n4/5 Rebuilding group summaries and duplicate clusters...")
        sum_rows = call_rpc(base_url, service_key, "admin_rebuild_tenant_group_summaries", {
            "p_tenant_id": args.tenant_id,
        })
        print(f"  Summary rows rebuilt: {sum_rows}")
        dup_groups = call_rpc(base_url, service_key, "admin_rebuild_tenant_duplicates", {
            "p_tenant_id": args.tenant_id,
        })
        print(f"  Duplicate groups rebuilt: {dup_groups}")

        print("\n5/5 Finalizing booth/dashboard stats & tenant name...")
        final_res = call_rpc(base_url, service_key, "admin_finalize_replaced_roll", {
            "p_job_id": job_id,
            "p_tenant_id": args.tenant_id,
            "p_new_tenant_name": None if args.keep_tenant_name else args.tenant_name,
        })
        print("Replacement complete:")
        print(json.dumps(final_res, ensure_ascii=False, indent=2))
    except Exception as exc:
        print(f"\nError during import ({exc}). Canceling job {job_id}...", file=sys.stderr)
        try:
            call_rpc(base_url, service_key, "admin_cancel_tenant_import", {
                "p_job_id": job_id,
                "p_tenant_id": args.tenant_id,
                "p_error": str(exc)[:500],
            })
        except Exception:
            pass
        sys.exit(1)


if __name__ == "__main__":
    main()
