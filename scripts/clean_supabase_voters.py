#!/usr/bin/env python3
"""
Cleans and sanitizes voter records in Supabase `public.voters` for demo quality:
1. Deletes rows with dirty/corrupt names, unwanted symbols, OCR script leakage,
   broken Devanagari matras/halants, camelCase typos (e.g. jJadhav / JJadhav),
   single-word incomplete names, garbled addresses, invalid ages, or invalid genders.
2. Normalizes remaining clean rows (strips invisible ZWJ/ZWNJ/BOM characters,
   collapses extra whitespace, fixes casing, normalizes gender 'इतर' -> 'O',
   recalculates first/last names cleanly).

Usage:
  python scripts/clean_supabase_voters.py           # dry-run report only
  python scripts/clean_supabase_voters.py --apply   # apply deletes & updates to Supabase
"""

import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV_PATH = os.path.join(ROOT_DIR, ".env")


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
            v = v.strip().strip('"').strip("'")
            os.environ.setdefault(k, v)


def collapse_clean(val):
    if val is None:
        return None
    # Strip invisible zero-width joiners/non-joiners/BOM and normalize spaces
    s = re.sub(r"[\u200c\u200d\ufeff\u00ad]+", "", str(val))
    s = re.sub(r"\s+", " ", s).strip()
    return s if s else None


# Strict validators after zero-width stripping
EN_WORD_RE = re.compile(r"^[A-Z][a-z]*$")  # Allows normal words & 1-char initial like 'A'
EN_WEIRD_LETTER_RE = re.compile(r"([a-zA-Z])\1\1|[bcdfghjklmnpqrstvwxyz]{5,}", re.I)

# Valid Marathi Devanagari characters + vowel signs + anusvara/visarga/chandrabindu/halant
MR_WORD_RE = re.compile(r"^[\u0900-\u0963\u0972-\u097F]+$")
MR_BROKEN_RE = re.compile(
    r"(?:^|\s)[\u0901-\u0903\u093A-\u094F\u0951-\u0957]"  # Leading matra/halant at word start
    r"|[\u094D]{2,}"                                         # Double halant/virama
    r"|[\u093E-\u094C]{2,}"                                  # Consecutive vowel matras
    r"|[\u0901-\u0903]{2,}"                                  # Consecutive anusvara/visarga
    r"|\uFFFD"                                               # Replacement char
)

# Address validators (more permissive for street/flat numbers & punctuation, but reject mixed script / OCR brackets)
ADDR_EN_BAD_RE = re.compile(r"[^A-Za-z0-9\s.,/\-()&:]")
ADDR_MR_BAD_RE = re.compile(
    r"[\uFFFD\[\]{}<>@#$%^*~`|_=+!?\"']|"
    r"(?:^|\s)[\u0901-\u0903\u093A-\u094F\u0951-\u0957]|"
    r"[\u094D]{2,}|[\u093E-\u094C]{2,}|[\u0901-\u0903]{2,}"
)


def is_clean_en_name(s, min_words=2):
    if not s:
        return False
    words = s.split(" ")
    if len(words) < min_words:
        return False
    for w in words:
        if not EN_WORD_RE.match(w):
            return False
        if EN_WEIRD_LETTER_RE.search(w):
            return False
    return True


def is_clean_mr_name(s, min_words=2):
    if not s:
        return False
    if MR_BROKEN_RE.search(s):
        return False
    words = s.split(" ")
    if len(words) < min_words:
        return False
    for w in words:
        if not MR_WORD_RE.match(w):
            return False
    return True


def evaluate_row(row):
    ne = collapse_clean(row.get("applicant_full_name_l1"))
    nm = collapse_clean(row.get("applicant_full_name"))
    re_ = collapse_clean(row.get("relation_full_name_l1"))
    rm = collapse_clean(row.get("relation_full_name"))
    ae = collapse_clean(row.get("v_address_l1"))
    am = collapse_clean(row.get("v_address"))
    gender = collapse_clean(row.get("gender"))
    age = row.get("age")

    # Normalize Marathi 'इतर' to 'O'
    if gender == "इतर":
        gender = "O"

    if not is_clean_en_name(ne, min_words=2):
        return "delete", "bad_en_name", None
    if not is_clean_mr_name(nm, min_words=2):
        return "delete", "bad_mr_name", None
    if re_ is not None and not is_clean_en_name(re_, min_words=1):
        return "delete", "bad_rel_en", None
    if rm is not None and not is_clean_mr_name(rm, min_words=1):
        return "delete", "bad_rel_mr", None
    if ae and ADDR_EN_BAD_RE.search(ae):
        return "delete", "bad_addr_en", None
    if am and ADDR_MR_BAD_RE.search(am):
        return "delete", "bad_addr_mr", None
    if age is None or not isinstance(age, int) or age < 18 or age > 110:
        return "delete", "bad_age", None
    if gender not in ("M", "F", "O", "Male", "Female", "Other"):
        return "delete", "bad_gender", None

    # Check whether normalized values differ from stored DB values
    mr_parts = nm.split(" ")
    en_parts = ne.split(" ")
    updates = {}
    if ne != row.get("applicant_full_name_l1"):
        updates["applicant_full_name_l1"] = ne
    if nm != row.get("applicant_full_name"):
        updates["applicant_full_name"] = nm
    if en_parts[0] != row.get("applicant_first_name_l1"):
        updates["applicant_first_name_l1"] = en_parts[0]
    if en_parts[-1] != row.get("applicant_last_name_l1"):
        updates["applicant_last_name_l1"] = en_parts[-1]
    if mr_parts[0] != row.get("applicant_first_name"):
        updates["applicant_first_name"] = mr_parts[0]
    if mr_parts[-1] != row.get("applicant_last_name"):
        updates["applicant_last_name"] = mr_parts[-1]
    if re_ != row.get("relation_full_name_l1"):
        updates["relation_full_name_l1"] = re_
    if rm != row.get("relation_full_name"):
        updates["relation_full_name"] = rm
    if ae != row.get("v_address_l1"):
        updates["v_address_l1"] = ae
    if am != row.get("v_address"):
        updates["v_address"] = am
    if gender != row.get("gender"):
        updates["gender"] = gender

    return ("update" if updates else "keep"), "clean", updates


def api_request(url, key, method="GET", payload=None, extra_headers=None):
    headers = {
        "apikey": key,
        "Authorization": f"Bearer {key}",
        "Content-Type": "application/json",
    }
    if extra_headers:
        headers.update(extra_headers)
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=60) as resp:
        raw = resp.read().decode("utf-8")
        return resp.status, dict(resp.headers), json.loads(raw) if raw else None


def fetch_all_voters(base_url, key):
    cols = ",".join([
        "id",
        "applicant_full_name",
        "applicant_full_name_l1",
        "applicant_first_name",
        "applicant_first_name_l1",
        "applicant_last_name",
        "applicant_last_name_l1",
        "relation_full_name",
        "relation_full_name_l1",
        "v_address",
        "v_address_l1",
        "age",
        "gender",
    ])
    rows = []
    page_size = 1000
    offset = 0
    while True:
        url = (
            f"{base_url}/rest/v1/voters?select={urllib.parse.quote(cols)}"
            f"&order=id.asc&limit={page_size}&offset={offset}"
        )
        _, _, chunk = api_request(url, key)
        if not chunk:
            break
        rows.extend(chunk)
        if len(chunk) < page_size:
            break
        offset += page_size
        print(f"  Fetched {len(rows)} rows...", end="\r", flush=True)
    print(f"  Fetched {len(rows)} rows total.          ")
    return rows


def main():
    apply = "--apply" in sys.argv
    load_env(ENV_PATH)
    base_url = os.environ.get("VITE_SUPABASE_URL", "").rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
    if not base_url or not service_key:
        print("Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env", file=sys.stderr)
        sys.exit(1)

    print("Fetching voters from Supabase...")
    rows = fetch_all_voters(base_url, service_key)

    to_delete = []
    to_update = []
    kept_clean = 0
    reason_counts = {}
    delete_samples = []

    for row in rows:
        action, reason, updates = evaluate_row(row)
        reason_counts[reason] = reason_counts.get(reason, 0) + 1
        if action == "delete":
            to_delete.append(row["id"])
            if len(delete_samples) < 15:
                delete_samples.append((
                    reason,
                    row.get("applicant_full_name_l1"),
                    row.get("applicant_full_name"),
                ))
        elif action == "update":
            to_update.append((row["id"], updates))
        else:
            kept_clean += 1

    print(f"\nSummary (Total scanned: {len(rows)}):")
    print(f"  Already clean & kept : {kept_clean}")
    print(f"  Normalized updates   : {len(to_update)}")
    print(f"  Unwanted/dirty delete: {len(to_delete)}")
    print(f"  Reason breakdown     : {reason_counts}")
    print(f"  Expected final count : {len(rows) - len(to_delete)}")
    print("\nSample rows to be removed:")
    for item in delete_samples:
        print(" ", item)

    if not apply:
        print("\nDry run complete. Pass --apply to execute deletes & updates.")
        return

    # Execute deletes in chunks of 100 UUIDs
    print(f"\nDeleting {len(to_delete)} dirty rows from Supabase...")
    deleted_done = 0
    for i in range(0, len(to_delete), 100):
        chunk_ids = to_delete[i : i + 100]
        in_clause = "(" + ",".join(chunk_ids) + ")"
        url = f"{base_url}/rest/v1/voters?id=in.{urllib.parse.quote(in_clause)}"
        for attempt in range(3):
            try:
                api_request(url, service_key, method="DELETE", extra_headers={"Prefer": "return=minimal"})
                break
            except urllib.error.HTTPError:
                if attempt == 2:
                    raise
                time.sleep(1.5 * (attempt + 1))
        deleted_done += len(chunk_ids)
        print(f"  Deleted {deleted_done}/{len(to_delete)}", end="\r", flush=True)
    print(f"  Deleted {deleted_done}/{len(to_delete)} rows.         ")

    # Execute normalizations
    print(f"Normalizing {len(to_update)} rows in Supabase...")
    updated_done = 0
    for row_id, upd in to_update:
        url = f"{base_url}/rest/v1/voters?id=eq.{urllib.parse.quote(row_id)}"
        for attempt in range(3):
            try:
                api_request(url, service_key, method="PATCH", payload=upd, extra_headers={"Prefer": "return=minimal"})
                break
            except urllib.error.HTTPError:
                if attempt == 2:
                    raise
                time.sleep(1.5 * (attempt + 1))
        updated_done += 1
        if updated_done % 50 == 0 or updated_done == len(to_update):
            print(f"  Updated {updated_done}/{len(to_update)}", end="\r", flush=True)
    print(f"  Updated {updated_done}/{len(to_update)} rows.         ")

    _, hdrs, _ = api_request(
        f"{base_url}/rest/v1/voters?select=id&limit=1",
        service_key,
        extra_headers={"Prefer": "count=exact"},
    )
    print("Live Supabase voters Content-Range:", hdrs.get("Content-Range") or hdrs.get("content-range"))


if __name__ == "__main__":
    main()
