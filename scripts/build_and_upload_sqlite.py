#!/usr/bin/env python3
"""
Builds a compact, pre-indexed SQLite snapshot (`voters.db` + `voters.db.gz`)
directly from a constituency Excel workbook (default: `27_Ward_Combined_All_Voters.xlsx`)
matching Flutter `LocalVoterDb` schema byte-for-byte, and optionally uploads it
to Supabase Storage bucket `tenant-voter-dbs/<tenant_id>/voters.db.gz`.

This keeps Supabase Postgres tiny (<20 MB) because only edited/voted rows
are stored in Postgres (`public.voter_edits`), while the base voter roll lives
as a single `.db.gz` file in Supabase Storage.

Usage:
  python scripts/build_and_upload_sqlite.py           # build .db & .db.gz locally
  python scripts/build_and_upload_sqlite.py --upload  # build & upload to Storage
"""

import argparse
import datetime
import gzip
import json
import os
import re
import sqlite3
import sys
import urllib.error
import urllib.request
import uuid

import openpyxl

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_XLSX = os.path.join(ROOT_DIR, "27_Ward_Combined_All_Voters.xlsx")
ENV_PATH = os.path.join(ROOT_DIR, ".env")
DEFAULT_TENANT_ID = "00000000-0000-4000-8000-000000000001"
BUCKET_NAME = "tenant-voter-dbs"

STOP_WORDS = {
    "road", "rd", "marg", "lane", "street", "st", "cross", "near", "nr", "opp",
    "opposite", "behind", "beside", "front", "plot", "survey", "gat", "no",
    "number", "flat", "room", "floor", "sector", "phase", "block", "ward",
    "pune", "pimpri", "chinchwad", "mumbai", "thane", "nashik", "nagpur",
    "maharashtra", "india", "pin", "pincode", "tal", "taluka", "dist",
    "district", "gaon", "village", "peth", "chowk", "chauk", "corner",
}

NAGAR_RE_EN = re.compile(
    r"\b([A-Za-z][A-Za-z0-9\-']*(?:\s+[A-Za-z][A-Za-z0-9\-']*)?\s+(?:Nagar|Ngr))\b",
    re.IGNORECASE,
)
SOCIETY_RE_EN = re.compile(
    r"\b([A-Za-z][A-Za-z0-9\-']*(?:\s+[A-Za-z][A-Za-z0-9\-']*)?\s+"
    r"(?:Society|Soc|Socity|Housing\s+Society|Co-?op\s+Hsg\s+Soc|CHS|Apartment|Apartments|Apt|Apts|"
    r"Residency|Heights|Tower|Towers|Enclave|Complex|Plaza|Corner|Niwas|Sadan|Smruti|"
    r"Darshan|Krupa|Building|Bldg|Imarat|Palace|Villa|Vihar|Kunj|Chawl|Chambers|Park|Classic))\b",
    re.IGNORECASE,
)
MUNICIPAL_PREFIXES = (
    "pimpri chinchwad", "pimpri", "chinchwad", "municipal", "mahanagarpalika",
    "pcmc", "pmc", "mahanagar", "corporation",
)


def load_env(path: str) -> None:
    if not os.path.exists(path):
        return
    with open(path, "r", encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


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


def extract_nagar_bucket(addr_mr: str | None, addr_en: str | None) -> tuple[str | None, str | None, str | None]:
    src = clean_text(addr_en) or ""
    m = NAGAR_RE_EN.search(src)
    if m:
        label = re.sub(r"\s+", " ", m.group(1)).strip(" ,.-")
        low = label.lower()
        if not any(low.startswith(p) for p in MUNICIPAL_PREFIXES):
            words = [w for w in low.split() if w not in STOP_WORDS]
            if words:
                key = re.sub(r"[^a-z0-9]", "", low)
                title = " ".join(w.capitalize() for w in label.split())
                title = re.sub(r"\bNgr\b", "Nagar", title)
                return key, title, title
    return None, None, None


def extract_society_bucket(addr_mr: str | None, addr_en: str | None) -> tuple[str | None, str | None, str | None]:
    src = clean_text(addr_en) or ""
    m = SOCIETY_RE_EN.search(src)
    if m:
        label = re.sub(r"\s+", " ", m.group(1)).strip(" ,.-")
        low = label.lower()
        if not any(low.startswith(p) for p in MUNICIPAL_PREFIXES):
            key = re.sub(r"\s+", " ", re.sub(r"[^a-z0-9 ]", " ", low)).strip()
            key = re.sub(r"\b(apts?|apartments?)\b", "apartment", key)
            key = re.sub(r"\b(socity|soc|housing society|co op hsg soc|chs)\b", "society", key)
            key = re.sub(r"\bbldg\b", "building", key)
            if key:
                title = " ".join(w.capitalize() for w in label.split())
                return key, title, title
    return None, None, None


def clean_mobile(val: str | None) -> str | None:
    if not val:
        return None
    digits = re.sub(r"\D", "", val)
    return digits or None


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


def build_mandrem_address(section: str | None, village: str | None) -> str | None:
    if section and village:
        if village.lower() in section.lower():
            return section
        return f"{section}, {village}"
    return section or village


def map_row(raw: dict[str, object], tenant_id: str, now_iso: str) -> tuple | None:
    is_mandrem = "Epic Number" in raw or "S.No" in raw or "Part Number" in raw
    if is_mandrem:
        epic = clean_text(raw.get("Epic Number"))
        if not epic:
            return None
        epic_up = epic.upper()
        row_id = str(uuid.uuid5(uuid.NAMESPACE_URL, f"voterpro:{tenant_id}:{epic_up}"))

        full_en = clean_text(raw.get("Name"))
        full_mr = clean_text(raw.get("Name (Translated)")) or full_en
        rel_en = clean_text(raw.get("Relative Name"))
        rel_mr = clean_text(raw.get("Relative Name (Translated)")) or rel_en

        fn_mr, ln_mr = split_first_last(full_mr)
        fn_en, ln_en = split_first_last(full_en)

        section_en = clean_text(raw.get("Section Name"))
        section_mr = clean_text(raw.get("Section Name (Translated)")) or section_en
        village = clean_text(raw.get("Main Town/Village"))
        addr_en = build_mandrem_address(section_en, village)
        addr_mr = section_mr or addr_en

        booth_en = clean_text(raw.get("Polling Station Address")) or clean_text(
            raw.get("Polling Station Name")
        )
        booth_mr = (
            clean_text(raw.get("Polling Station Address (Translated)"))
            or clean_text(raw.get("Polling Station Name (Translated)"))
            or booth_en
        )

        slno = clean_int(raw.get("S.No"))
        house = clean_text(raw.get("House Number"))
        age = clean_int(raw.get("Age"))
        gender = normalize_gender(raw.get("Gender"))
        part_no = clean_text(raw.get("Part Number"))
        ac_no = clean_text(raw.get("AC No"))
        rel_type = clean_text(raw.get("Relation Type"))
        mobile = clean_text(raw.get("Mobile Number"))
        if mobile:
            mobile = re.sub(r"[^\d+]", "", mobile) or None
        caste = clean_text(raw.get("Caste"))
        birthday = clean_birthday(raw.get("DOB"))
    else:
        epic = clean_text(raw.get("EPIC No") or raw.get("epic_number") or raw.get("CARD NO"))
        if not epic:
            return None
        epic_up = epic.upper()
        row_id = str(uuid.uuid5(uuid.NAMESPACE_URL, f"voterpro:{tenant_id}:{epic_up}"))

        full_mr = clean_text(raw.get("Candidate Name") or raw.get("applicant_full_name"))
        full_en = clean_text(raw.get("Candidate Name_Eng") or raw.get("applicant_full_name_l1")) or full_mr
        rel_mr = clean_text(raw.get("Relation Name") or raw.get("relation_full_name"))
        rel_en = clean_text(raw.get("Relation Name_Eng") or raw.get("relation_full_name_l1")) or rel_mr

        fn_mr, ln_mr = split_first_last(full_mr)
        fn_en, ln_en = split_first_last(full_en)

        addr_mr = clean_text(raw.get("Address") or raw.get("v_address"))
        addr_en = clean_text(raw.get("Address Eng") or raw.get("v_address_l1")) or addr_mr
        booth_mr = None
        booth_en = None

        slno = clean_int(raw.get("Serial No") or raw.get("slnoinpart"))
        house = clean_text(raw.get("House No") or raw.get("house_number"))
        age = clean_int(raw.get("Age") or raw.get("age"))
        gender = normalize_gender(raw.get("Gender") or raw.get("gender"))
        part_no = clean_text(raw.get("Part No") or raw.get("part_no"))
        ac_no = clean_text(raw.get("AC No") or raw.get("ac_no"))
        rel_type = clean_text(raw.get("Relation Type") or raw.get("relation_type"))
        mobile = clean_text(raw.get("Mobile") or raw.get("mobile_number"))
        caste = clean_text(raw.get("Caste") or raw.get("caste"))
        birthday = clean_birthday(raw.get("Birthday") or raw.get("birthday"))

    n_key, n_mr, n_en = extract_nagar_bucket(addr_mr, addr_en)
    s_key, s_mr, s_en = extract_society_bucket(addr_mr, addr_en)

    return (
        row_id,
        tenant_id,
        slno,
        epic_up,
        full_mr,
        full_en,
        fn_mr,
        fn_en,
        ln_mr,
        ln_en,
        rel_mr,
        rel_en,
        rel_type,
        house,
        age,
        gender,
        addr_mr,
        addr_en,
        booth_mr,
        booth_en,
        ac_no,
        part_no,
        mobile,
        None,  # party_worker
        None,  # visited_by
        caste,
        None,  # nagar
        None,  # society
        None,  # education
        None,  # profession
        None,  # survey_status
        None,  # favor_status
        None,  # party
        0,     # has_voted
        0,     # is_dead
        0,     # is_special
        birthday,
        now_iso,
        epic_up.lower(),
        clean_mobile(mobile),
        fn_mr.lower() if fn_mr else None,
        fn_en.lower() if fn_en else None,
        ln_mr.lower() if ln_mr else None,
        ln_en.lower() if ln_en else None,
        full_mr.lower() if full_mr else None,
        full_en.lower() if full_en else None,
        n_key,
        n_mr,
        n_en,
        s_key,
        s_mr,
        s_en,
    )


def create_sqlite_snapshot(xlsx_paths: list[str], db_path: str, tenant_id: str) -> int:
    now_iso = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    rows = []
    seen_epics: set[str] = set()
    for xlsx_path in xlsx_paths:
        print(f"  Reading {xlsx_path} ...", flush=True)
        wb = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=True)
        ws = wb[wb.sheetnames[0]]
        it = ws.iter_rows(values_only=True)
        headers = [clean_text(h) or f"col_{i}" for i, h in enumerate(next(it))]

        for values in it:
            if not any(values):
                continue
            raw = dict(zip(headers, values))
            rec = map_row(raw, tenant_id, now_iso)
            if not rec:
                continue
            epic = rec[3]
            if epic in seen_epics:
                continue
            seen_epics.add(epic)
            rows.append(rec)
        wb.close()

    if os.path.exists(db_path):
        os.remove(db_path)

    conn = sqlite3.connect(db_path)
    try:
        conn.execute("PRAGMA journal_mode = DELETE;")
        conn.execute("PRAGMA synchronous = OFF;")
        conn.execute("PRAGMA temp_store = MEMORY;")
        conn.execute("PRAGMA user_version = 1;")

        conn.execute("""
            CREATE TABLE IF NOT EXISTS voters (
                id TEXT PRIMARY KEY,
                tenant_id TEXT NOT NULL,
                slnoinpart INTEGER,
                epic_number TEXT,
                applicant_full_name TEXT,
                applicant_full_name_l1 TEXT,
                applicant_first_name TEXT,
                applicant_first_name_l1 TEXT,
                applicant_last_name TEXT,
                applicant_last_name_l1 TEXT,
                relation_full_name TEXT,
                relation_full_name_l1 TEXT,
                relation_type TEXT,
                house_number TEXT,
                age INTEGER,
                gender TEXT,
                v_address TEXT,
                v_address_l1 TEXT,
                booth_address TEXT,
                booth_address_l1 TEXT,
                ac_no TEXT,
                part_no TEXT,
                mobile_number TEXT,
                party_worker TEXT,
                visited_by TEXT,
                caste TEXT,
                nagar TEXT,
                society TEXT,
                education TEXT,
                profession TEXT,
                survey_status TEXT,
                favor_status TEXT,
                party TEXT,
                has_voted INTEGER NOT NULL DEFAULT 0,
                is_dead INTEGER NOT NULL DEFAULT 0,
                is_special INTEGER NOT NULL DEFAULT 0,
                birthday TEXT,
                updated_at TEXT,
                epic_lower TEXT,
                mobile_clean TEXT,
                first_lower TEXT,
                first_l1_lower TEXT,
                last_lower TEXT,
                last_l1_lower TEXT,
                full_lower TEXT,
                full_l1_lower TEXT,
                nagar_key TEXT,
                nagar_label_mr TEXT,
                nagar_label_en TEXT,
                society_key TEXT,
                society_label_mr TEXT,
                society_label_en TEXT
            )
        """)

        conn.execute("""
            CREATE TABLE IF NOT EXISTS offline_meta (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                tenant_id TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'none',
                sync_mode TEXT NOT NULL DEFAULT 'pg_sync',
                total_voters INTEGER NOT NULL DEFAULT 0,
                downloaded_voters INTEGER NOT NULL DEFAULT 0,
                summary_version INTEGER NOT NULL DEFAULT 1,
                last_full_sync_at TEXT,
                last_delta_sync_at TEXT
            )
        """)

        conn.execute("""
            CREATE TABLE IF NOT EXISTS pending_mutations (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                tenant_id TEXT NOT NULL,
                voter_id TEXT NOT NULL,
                op_type TEXT NOT NULL,
                payload_json TEXT NOT NULL,
                created_at_ms INTEGER NOT NULL,
                retry_count INTEGER NOT NULL DEFAULT 0,
                last_error TEXT
            )
        """)

        placeholders = ",".join(["?"] * 52)
        conn.executemany(f"INSERT INTO voters VALUES ({placeholders})", rows)

        conn.execute(
            """
            INSERT INTO offline_meta (
                id, tenant_id, status, sync_mode, total_voters, downloaded_voters,
                summary_version, last_full_sync_at, last_delta_sync_at
            ) VALUES (1, ?, 'ready', 'storage_db', ?, ?, 1, ?, ?)
            """,
            (tenant_id, len(rows), len(rows), now_iso, now_iso),
        )

        indexes = [
            "CREATE INDEX IF NOT EXISTS idx_lv_part_slno ON voters (part_no, slnoinpart, id)",
            "CREATE INDEX IF NOT EXISTS idx_lv_slno_id ON voters (slnoinpart, id)",
            "CREATE INDEX IF NOT EXISTS idx_lv_epic ON voters (epic_lower)",
            "CREATE INDEX IF NOT EXISTS idx_lv_first ON voters (first_lower)",
            "CREATE INDEX IF NOT EXISTS idx_lv_first_l1 ON voters (first_l1_lower)",
            "CREATE INDEX IF NOT EXISTS idx_lv_last ON voters (last_lower)",
            "CREATE INDEX IF NOT EXISTS idx_lv_last_l1 ON voters (last_l1_lower)",
            "CREATE INDEX IF NOT EXISTS idx_lv_mobile ON voters (mobile_clean)",
            "CREATE INDEX IF NOT EXISTS idx_lv_house ON voters (part_no, house_number)",
            "CREATE INDEX IF NOT EXISTS idx_lv_voted ON voters (has_voted, part_no, slnoinpart)",
            "CREATE INDEX IF NOT EXISTS idx_lv_special ON voters (is_special, applicant_full_name)",
            "CREATE INDEX IF NOT EXISTS idx_lv_dead ON voters (is_dead)",
            "CREATE INDEX IF NOT EXISTS idx_lv_birthday ON voters (birthday)",
            "CREATE INDEX IF NOT EXISTS idx_lv_nagar ON voters (nagar_key, part_no)",
            "CREATE INDEX IF NOT EXISTS idx_lv_society ON voters (society_key, part_no)",
            "CREATE INDEX IF NOT EXISTS idx_lv_pm_created ON pending_mutations (created_at_ms, id)",
        ]
        for idx_sql in indexes:
            conn.execute(idx_sql)

        conn.execute("ANALYZE;")
        conn.commit()
        conn.execute("VACUUM;")
    finally:
        conn.close()

    return len(rows)


def ensure_bucket_exists(base_url: str, service_key: str) -> None:
    url = f"{base_url}/storage/v1/bucket"
    body = json.dumps({"id": BUCKET_NAME, "name": BUCKET_NAME, "public": False}).encode("utf-8")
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
        with urllib.request.urlopen(req, timeout=30) as resp:
            resp.read()
            print(f"Created storage bucket '{BUCKET_NAME}'.")
    except urllib.error.HTTPError as e:
        if e.code in (400, 409):
            return
        err_body = e.read().decode("utf-8", errors="replace")
        if "already exists" in err_body.lower() or "duplicate" in err_body.lower():
            return
        raise RuntimeError(f"Bucket check failed (HTTP {e.code}): {err_body}") from e


def upload_to_supabase_storage(
    base_url: str,
    service_key: str,
    tenant_id: str,
    gz_path: str,
) -> None:
    ensure_bucket_exists(base_url, service_key)
    object_path = f"{tenant_id}/voters.db.gz"
    url = f"{base_url}/storage/v1/object/{BUCKET_NAME}/{object_path}"
    with open(gz_path, "rb") as f:
        data = f.read()

    req = urllib.request.Request(
        url,
        data=data,
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
            "Content-Type": "application/gzip",
            "x-upsert": "true",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            body = resp.read().decode("utf-8", errors="replace")
            print(f"Uploaded {object_path} ({len(data) / (1024 * 1024):.2f} MB): {body}")
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Storage upload failed (HTTP {e.code}): {err_body}") from e


def resolve_input_workbooks(xlsx_arg: str | None) -> list[str]:
    if xlsx_arg:
        if os.path.isdir(xlsx_arg):
            return sorted(
                os.path.join(xlsx_arg, f)
                for f in os.listdir(xlsx_arg)
                if f.lower().endswith(".xlsx") and not f.startswith("~$")
            )
        if os.path.exists(xlsx_arg):
            return [xlsx_arg]
        raise FileNotFoundError(f"Workbook not found: {xlsx_arg}")
    if os.path.exists(DEFAULT_XLSX):
        return [DEFAULT_XLSX]
    excel_dir = os.path.join(ROOT_DIR, "excel")
    if os.path.isdir(excel_dir):
        files = sorted(
            os.path.join(excel_dir, f)
            for f in os.listdir(excel_dir)
            if f.lower().endswith(".xlsx") and not f.startswith("~$")
        )
        if files:
            return files
    raise FileNotFoundError("No input Excel workbook found. Pass --xlsx <path-or-folder>.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build compressed SQLite snapshot & upload to Supabase Storage.")
    parser.add_argument("--xlsx", default=None, help="Path to an .xlsx file or directory of .xlsx files.")
    parser.add_argument("--tenant-id", default=DEFAULT_TENANT_ID)
    parser.add_argument("--out-dir", default=os.path.join(ROOT_DIR, "build_snapshots"))
    parser.add_argument("--upload", action="store_true")
    args = parser.parse_args()

    xlsx_paths = resolve_input_workbooks(args.xlsx)
    os.makedirs(args.out_dir, exist_ok=True)
    db_path = os.path.join(args.out_dir, f"voters_{args.tenant_id}.db")
    gz_path = f"{db_path}.gz"

    print(f"Building SQLite snapshot from {len(xlsx_paths)} workbook(s) ...")
    count = create_sqlite_snapshot(xlsx_paths, db_path, args.tenant_id)
    with open(db_path, "rb") as src, gzip.open(gz_path, "wb", compresslevel=9) as dst:
        while chunk := src.read(1024 * 1024):
            dst.write(chunk)

    db_mb = os.path.getsize(db_path) / (1024 * 1024)
    gz_mb = os.path.getsize(gz_path) / (1024 * 1024)
    print(f"Built {count} unique voters -> .db={db_mb:.2f} MB, .db.gz={gz_mb:.2f} MB")
    print(f"Output files:\n  {db_path}\n  {gz_path}")

    if not args.upload:
        print("\nRun with --upload to push voters.db.gz into Supabase Storage bucket 'tenant-voter-dbs'.")
        return

    load_env(ENV_PATH)
    base_url = os.environ.get("VITE_SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    if not base_url or not service_key:
        print("Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env", file=sys.stderr)
        sys.exit(1)

    upload_to_supabase_storage(base_url, service_key, args.tenant_id, gz_path)


if __name__ == "__main__":
    main()

