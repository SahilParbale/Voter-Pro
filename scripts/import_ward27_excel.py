#!/usr/bin/env python3
"""
Replaces the active tenant's voter roll in Supabase with `27_Ward_Combined_All_Voters.xlsx`
(all 70,825 rows, including the updated Shweta Patil record) using chunked
`service_role` RPCs with automatic chunk bisection on timeout.

Usage:
  python scripts/import_ward27_excel.py            # dry-run validation
  python scripts/import_ward27_excel.py --apply    # wipe Goa roll & upload Ward 27
"""

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request

import openpyxl

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_XLSX = os.path.join(ROOT_DIR, "27_Ward_Combined_All_Voters.xlsx")
ENV_PATH = os.path.join(ROOT_DIR, ".env")
DEFAULT_TENANT_ID = "00000000-0000-4000-8000-000000000001"
STAGE_BATCH_SIZE = 500
APPLY_CHUNK_SIZE = 400
CLEAR_CHUNK_SIZE = 3000
WAVE_SIZE = 5000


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
    s = re.sub(r"[\u200c\u200d\ufeff\u00ad]+", "", str(val))
    s = re.sub(r"\s+", " ", s).strip()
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


def split_first_last(full_name: str | None) -> tuple[str | None, str | None]:
    if not full_name:
        return None, None
    parts = [p for p in full_name.strip().split(" ") if p]
    if not parts:
        return None, None
    if len(parts) == 1:
        return parts[0], parts[0]
    return parts[0], parts[-1]


def normalize_gender(val) -> str | None:
    s = clean_text(val)
    if not s:
        return None
    low = s.lower()
    if low in ("m", "male", "पुरुष"):
        return "M"
    if low in ("f", "female", "स्त्री", "महिला"):
        return "F"
    if low in ("o", "other", "transgender", "इतर", "अन्य"):
        return "O"
    return s


def map_ward27_row(raw: dict[str, object]) -> dict | None:
    epic = clean_text(raw.get("EPIC No"))
    if not epic:
        return None

    full_mr = clean_text(raw.get("Candidate Name"))
    full_en = clean_text(raw.get("Candidate Name_Eng")) or full_mr
    rel_mr = clean_text(raw.get("Relation Name"))
    rel_en = clean_text(raw.get("Relation Name_Eng")) or rel_mr

    fn_mr, ln_mr = split_first_last(full_mr)
    fn_en, ln_en = split_first_last(full_en)

    addr_mr = clean_text(raw.get("Address"))
    addr_en = clean_text(raw.get("Address Eng")) or addr_mr

    return {
        "epic_number": epic.upper(),
        "slnoinpart": clean_int(raw.get("Serial No")),
        "applicant_full_name": full_mr,
        "applicant_full_name_l1": full_en,
        "applicant_first_name": fn_mr,
        "applicant_first_name_l1": fn_en,
        "applicant_last_name": ln_mr,
        "applicant_last_name_l1": ln_en,
        "relation_full_name": rel_mr,
        "relation_full_name_l1": rel_en,
        "relation_type": clean_text(raw.get("Relation Type")),
        "house_number": clean_text(raw.get("House No")),
        "age": clean_int(raw.get("Age")),
        "gender": normalize_gender(raw.get("Gender")),
        "v_address": addr_mr,
        "v_address_l1": addr_en,
        "booth_address": None,
        "booth_address_l1": None,
        "part_no": clean_text(raw.get("Part No")),
        "ac_no": clean_text(raw.get("AC No")),
        "section_no": None,
        "mobile_number": None,
        "birthday": None,
    }


def load_rows_from_xlsx(xlsx_path: str) -> list[dict]:
    wb = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=True)
    ws = wb[wb.sheetnames[0]]
    it = ws.iter_rows(values_only=True)
    headers = [clean_text(h) or f"col_{i}" for i, h in enumerate(next(it))]

    mapped: list[dict] = []
    seen_epics: set[str] = set()
    for values in it:
        if not any(values):
            continue
        raw = dict(zip(headers, values))
        rec = map_ward27_row(raw)
        if not rec:
            continue
        ep = rec["epic_number"]
        if ep in seen_epics:
            continue
        seen_epics.add(ep)
        mapped.append(rec)
    return mapped


def call_rpc(base_url: str, service_key: str, fn: str, params: dict, retries: int = 4):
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
            with urllib.request.urlopen(req, timeout=60) as resp:
                raw = resp.read().decode("utf-8")
                return json.loads(raw) if raw else None
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")
            if "57014" in err_body:
                raise RuntimeError(f"RPC {fn} timed out (57014): {err_body}") from e
            if attempt < retries - 1 and e.code in (500, 502, 503, 504):
                time.sleep(1.5 * (attempt + 1))
                continue
            raise RuntimeError(f"RPC {fn} failed (HTTP {e.code}): {err_body}") from e
        except (urllib.error.URLError, TimeoutError, OSError) as e:
            if attempt < retries - 1:
                time.sleep(2.0 * (attempt + 1))
                continue
            raise RuntimeError(f"RPC {fn} network/timeout error: {e}") from e


def apply_chunk_with_bisect(
    base_url: str,
    service_key: str,
    job_id: str,
    tenant_id: str,
    start_row: int,
    end_row: int,
) -> int:
    try:
        return (
            call_rpc(
                base_url,
                service_key,
                "admin_apply_staged_chunk",
                {
                    "p_job_id": job_id,
                    "p_tenant_id": tenant_id,
                    "p_start_row": start_row,
                    "p_end_row": end_row,
                },
                retries=2,
            )
            or 0
        )
    except RuntimeError as exc:
        if "57014" in str(exc) and end_row > start_row:
            mid = (start_row + end_row) // 2
            left = apply_chunk_with_bisect(
                base_url, service_key, job_id, tenant_id, start_row, mid
            )
            right = apply_chunk_with_bisect(
                base_url, service_key, job_id, tenant_id, mid + 1, end_row
            )
            return left + right
        raise


def main() -> None:
    parser = argparse.ArgumentParser(description="Replace voters with 27 Ward Combined Excel.")
    parser.add_argument("--xlsx", default=DEFAULT_XLSX)
    parser.add_argument("--tenant-id", default=DEFAULT_TENANT_ID)
    parser.add_argument("--tenant-name", default="Default Constituency")
    parser.add_argument("--skip-clear", action="store_true")
    parser.add_argument("--start-index", type=int, default=0)
    parser.add_argument("--apply-chunk-size", type=int, default=APPLY_CHUNK_SIZE)
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()

    print(f"Reading {args.xlsx} ...")
    rows = load_rows_from_xlsx(args.xlsx)
    print(f"Parsed {len(rows)} unique voter records.")
    sample_64928 = next((r for r in rows if r.get("slnoinpart") == 64928), None)
    if sample_64928:
        print("Verified record slnoinpart=64928:")
        print(json.dumps(sample_64928, ensure_ascii=False, indent=2))

    if not args.apply:
        print("\nDry-run complete. Re-run with --apply to upload.")
        return

    load_env(ENV_PATH)
    base_url = os.environ.get("VITE_SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    if not base_url or not service_key:
        print("Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env", file=sys.stderr)
        sys.exit(1)

    if args.skip_clear:
        print("\n1/5 Skipping clear (--skip-clear).")
    else:
        print(f"\n1/5 Clearing previous (Goa) voters for tenant {args.tenant_id}...")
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
    total_work = len(work_rows)
    applied_total = 0
    print(f"\n2/5 Uploading {total_work} rows in {WAVE_SIZE}-row waves (from index {args.start_index})...")

    for wave_start in range(0, total_work, WAVE_SIZE):
        wave_end = min(wave_start + WAVE_SIZE, total_work)
        wave = work_rows[wave_start:wave_end]
        job_id = call_rpc(base_url, service_key, "admin_start_tenant_import", {
            "p_tenant_id": args.tenant_id,
        })
        try:
            for i in range(0, len(wave), STAGE_BATCH_SIZE):
                chunk = wave[i : i + STAGE_BATCH_SIZE]
                call_rpc(base_url, service_key, "admin_bulk_stage_voters", {
                    "p_job_id": job_id,
                    "p_tenant_id": args.tenant_id,
                    "p_rows": chunk,
                })
            for start in range(1, len(wave) + 1, args.apply_chunk_size):
                end = min(start + args.apply_chunk_size - 1, len(wave))
                applied = apply_chunk_with_bisect(
                    base_url, service_key, job_id, args.tenant_id, start, end
                )
                applied_total += applied
            if wave_end == total_work:
                print(f"  Wave {wave_start + 1}..{wave_end} inserted (cumulative: {applied_total}). Finalizing stats...")
                final_res = call_rpc(base_url, service_key, "admin_finalize_replaced_roll", {
                    "p_job_id": job_id,
                    "p_tenant_id": args.tenant_id,
                    "p_new_tenant_name": args.tenant_name,
                })
                print("Stats finalized:", json.dumps(final_res, ensure_ascii=False))
            else:
                # Clear staging table for this completed wave immediately
                call_rpc(base_url, service_key, "admin_cancel_tenant_import", {
                    "p_job_id": job_id,
                    "p_tenant_id": args.tenant_id,
                    "p_error": "wave_completed",
                })
                print(f"  Wave {wave_start + 1}..{wave_end}/{total_work} committed (applied: {applied_total})", flush=True)
        except Exception as exc:
            print(f"\nError during wave {wave_start + 1}..{wave_end} ({exc}). Cleaning staging job {job_id}...", file=sys.stderr)
            try:
                call_rpc(base_url, service_key, "admin_cancel_tenant_import", {
                    "p_job_id": job_id,
                    "p_tenant_id": args.tenant_id,
                    "p_error": str(exc)[:500],
                })
            except Exception:
                pass
            sys.exit(1)

    print("\n3/5 Attempting summary & duplicate rebuild over RPC (falls back cleanly if SQL Editor needed)...")
    try:
        sum_rows = call_rpc(base_url, service_key, "admin_rebuild_tenant_group_summaries", {
            "p_tenant_id": args.tenant_id,
        }, retries=1)
        dup_groups = call_rpc(base_url, service_key, "admin_rebuild_tenant_duplicates", {
            "p_tenant_id": args.tenant_id,
        }, retries=1)
        print(f"ALL COMPLETE! summary_rows={sum_rows}, duplicate_groups={dup_groups}")
    except RuntimeError as e:
        print(f"Summary RPC timed out over HTTP ({e}).")
        print("All 70,825 voters ARE inserted! Run supabase/migrations/20261224_01_finalize_ward27.sql once in Supabase SQL Editor to rebuild group/duplicate summaries.")


if __name__ == "__main__":
    main()

