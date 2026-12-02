#!/usr/bin/env python3
"""
Bulk-imports all voter Excel files from ./excel/*.xlsx into Supabase public.voters
using only Python standard library (zero third-party dependencies).
Reads VITE_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY from ./.env.
"""

import glob
import json
import os
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
import zipfile

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXCEL_DIR = os.path.join(ROOT_DIR, "excel")
ENV_PATH = os.path.join(ROOT_DIR, ".env")
BATCH_SIZE = 500
NS = {"a": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}


def load_env(path):
    if not os.path.exists(path):
        return
    with open(path, "r", encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            k = k.strip()
            v = v.strip()
            if (v.startswith('"') and v.endswith('"')) or (v.startswith("'") and v.endswith("'")):
                v = v[1:-1]
            os.environ.setdefault(k, v)


def clean_str(val):
    if val is None:
        return None
    s = str(val).strip()
    return s if s else None


def clean_int(val):
    s = clean_str(val)
    if not s:
        return None
    try:
        return int(float(s))
    except ValueError:
        return None


def split_name(full_name):
    if not full_name:
        return None, None
    parts = [p for p in full_name.strip().split() if p]
    if not parts:
        return None, None
    if len(parts) == 1:
        return parts[0], parts[0]
    return parts[0], parts[-1]


def col_index_from_ref(ref):
    letters = "".join(ch for ch in ref if ch.isalpha())
    idx = 0
    for ch in letters:
        idx = idx * 26 + (ord(ch.upper()) - ord("A") + 1)
    return idx - 1


def read_xlsx_rows(path):
    with zipfile.ZipFile(path) as z:
        shared = []
        if "xl/sharedStrings.xml" in z.namelist():
            root = ET.fromstring(z.read("xl/sharedStrings.xml"))
            t_tag = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t"
            for si in root.findall("a:si", NS):
                shared.append("".join(el.text or "" for el in si.iter(t_tag)))

        sheet_files = sorted(
            n for n in z.namelist() if n.startswith("xl/worksheets/sheet") and n.endswith(".xml")
        )
        if not sheet_files:
            return []

        t_tag = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t"
        sroot = ET.fromstring(z.read(sheet_files[0]))
        rows = sroot.findall(".//a:sheetData/a:row", NS)
        headers = None
        records = []

        for idx, row in enumerate(rows):
            cells = {}
            max_c = 0
            for c in row.findall("a:c", NS):
                ref = c.attrib.get("r", "")
                c_idx = col_index_from_ref(ref) if ref else max_c
                max_c = max(max_c, c_idx + 1)
                t = c.attrib.get("t")
                v = c.find("a:v", NS)
                is_el = c.find("a:is", NS)
                if t == "s" and v is not None and v.text is not None:
                    val = shared[int(v.text)]
                elif t == "inlineStr" and is_el is not None:
                    val = "".join(el.text or "" for el in is_el.iter(t_tag))
                elif v is not None:
                    val = v.text or ""
                else:
                    val = ""
                cells[c_idx] = val

            row_list = [cells.get(k, "") for k in range(max_c)]
            if idx == 0:
                headers = row_list
            elif headers:
                if len(row_list) < len(headers):
                    row_list.extend([""] * (len(headers) - len(row_list)))
                records.append(dict(zip(headers, row_list)))
        return records


def map_row(row):
    epic = clean_str(row.get("EPIC No"))
    if not epic:
        return None
    full_mr = clean_str(row.get("Candidate Name"))
    full_en = clean_str(row.get("Candidate Name_Eng"))
    rel_mr = clean_str(row.get("Relation Name"))
    rel_en = clean_str(row.get("Relation Name_Eng"))
    fn_mr, ln_mr = split_name(full_mr)
    fn_en, ln_en = split_name(full_en)

    return {
        "slnoinpart": clean_int(row.get("Serial No")),
        "epic_number": epic,
        "applicant_full_name": full_mr,
        "applicant_full_name_l1": full_en,
        "applicant_first_name": fn_mr,
        "applicant_first_name_l1": fn_en,
        "applicant_last_name": ln_mr,
        "applicant_last_name_l1": ln_en,
        "relation_full_name": rel_mr,
        "relation_full_name_l1": rel_en,
        "relation_type": clean_str(row.get("Relation Type")),
        "house_number": clean_str(row.get("House No")),
        "age": clean_int(row.get("Age")),
        "gender": clean_str(row.get("Gender")),
        "v_address": clean_str(row.get("Address")),
        "v_address_l1": clean_str(row.get("Address Eng")),
        "ac_no": clean_str(row.get("AC No")),
        "part_no": clean_str(row.get("Part No")),
        "new_sr_no": clean_str(row.get("New Sr No")),
    }


def request_supabase(url, key, method="GET", payload=None, extra_headers=None):
    headers = {
        "apikey": key,
        "Authorization": f"Bearer {key}",
        "Content-Type": "application/json",
    }
    if extra_headers:
        headers.update(extra_headers)
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            body = resp.read().decode("utf-8")
            return resp.status, resp.headers, body
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {e.code}: {body}") from e


def check_schema_ready(base_url, key):
    try:
        request_supabase(
            f"{base_url}/rest/v1/voters?select=id&limit=1",
            key,
            method="GET",
            extra_headers={"Prefer": "count=exact"},
        )
    except RuntimeError as e:
        print(f"Supabase schema check failed: {e}", file=sys.stderr)
        if "PGRST205" in str(e) or "Could not find the table" in str(e):
            print(
                "\nAction required: Run supabase/full_schema_setup.sql in your Supabase SQL Editor first:\n"
                "  https://supabase.com/dashboard/project/wqmemdlmamqojtmzcoja/sql/new\n",
                file=sys.stderr,
            )
        sys.exit(1)


def main():
    load_env(ENV_PATH)
    base_url = os.environ.get("VITE_SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")

    if not base_url or not service_key:
        print("Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env", file=sys.stderr)
        sys.exit(1)

    check_schema_ready(base_url, service_key)

    files = sorted(glob.glob(os.path.join(EXCEL_DIR, "*.xlsx")))
    if not files:
        print(f"No .xlsx files found in {EXCEL_DIR}", file=sys.stderr)
        sys.exit(1)

    print(f"Found {len(files)} Excel files in {EXCEL_DIR}")
    upsert_url = f"{base_url}/rest/v1/voters?on_conflict=epic_number"
    upsert_headers = {"Prefer": "resolution=merge-duplicates,return=minimal"}

    total_pushed = 0
    for path in files:
        name = os.path.basename(path)
        raw_rows = read_xlsx_rows(path)
        mapped = [rec for rec in (map_row(r) for r in raw_rows) if rec is not None]
        print(f"\nProcessing {name}: {len(mapped)} valid rows")

        for i in range(0, len(mapped), BATCH_SIZE):
            batch = mapped[i : i + BATCH_SIZE]
            for attempt in range(3):
                try:
                    request_supabase(
                        upsert_url,
                        service_key,
                        method="POST",
                        payload=batch,
                        extra_headers=upsert_headers,
                    )
                    break
                except RuntimeError as e:
                    if attempt == 2:
                        raise
                    time.sleep(1.5 * (attempt + 1))
            total_pushed += len(batch)
            done = min(i + BATCH_SIZE, len(mapped))
            print(f"  Uploaded {done}/{len(mapped)} (cumulative: {total_pushed})", end="\r", flush=True)

        print(f"  Completed {name}: {len(mapped)} rows pushed.                    ")

    _, hdrs, _ = request_supabase(
        f"{base_url}/rest/v1/voters?select=id&limit=1",
        service_key,
        method="GET",
        extra_headers={"Prefer": "count=exact"},
    )
    content_range = hdrs.get("Content-Range", "unknown")
    print(f"\nImport complete. Total processed: {total_pushed}. Supabase Content-Range: {content_range}")


if __name__ == "__main__":
    main()
