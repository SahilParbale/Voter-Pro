-- ============================================================================
-- Migration: 20261225_08_nagar_society_language_clean.sql
-- Purpose:
--   Ensure `Nagar Wise` and `Society Wise` always provide clean English-only
--   labels in `label_en` (and clean Devanagari labels in `label_mr`) and merge
--   Marathi-only rows into canonical English keys instead of creating duplicate
--   Marathi entries alongside English ones or letting `MAX(label_en COLLATE "C")`
--   pick Devanagari over ASCII English.
-- ============================================================================

CREATE OR REPLACE FUNCTION public._devanagari_to_latin(p_text TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $dev_to_lat$
DECLARE
  v_in       TEXT := pg_catalog.btrim(COALESCE(p_text, ''));
  v_tokens   TEXT[];
  v_out      TEXT[] := ARRAY[]::text[];
  v_tok      TEXT;
  v_mapped   TEXT;
  v_len      INTEGER;
  v_idx      INTEGER;
  v_ch       TEXT;
  v_next     TEXT;
  v_cp       INTEGER;
  v_next_cp  INTEGER;
  v_w        TEXT;
  v_cons     TEXT;
  v_matra    TEXT;
  v_is_c     BOOLEAN;
BEGIN
  IF v_in = '' THEN
    RETURN '';
  END IF;

  -- Quick ASCII-only fast path (also normalize Devanagari digits ०-९)
  v_in := pg_catalog.translate(v_in, '०१२३४५६७८९', '0123456789');
  IF pg_catalog.ascii(pg_catalog.regexp_replace(v_in, '[A-Za-z0-9 .,/''()-]+', '', 'g')) = 0 THEN
    RETURN pg_catalog.initcap(pg_catalog.regexp_replace(v_in, '\s+', ' ', 'g'));
  END IF;

  v_tokens := pg_catalog.string_to_array(pg_catalog.regexp_replace(v_in, '\s+', ' ', 'g'), ' ');
  FOR t_i IN 1..COALESCE(pg_catalog.array_length(v_tokens, 1), 0) LOOP
    v_tok := pg_catalog.btrim(v_tokens[t_i]);
    IF v_tok = '' THEN
      CONTINUE;
    END IF;

    -- Common domain vocabulary overrides for natural English output
    v_mapped := CASE v_tok
      WHEN 'सोसायटी'     THEN 'Society'
      WHEN 'अपार्टमेंट'   THEN 'Apartment'
      WHEN 'अॅपार्टमेंट' THEN 'Apartment'
      WHEN 'बिल्डिंग'     THEN 'Building'
      WHEN 'बिल्डींग'    THEN 'Building'
      WHEN 'इमारत'       THEN 'Imarat'
      WHEN 'कॉम्प्लेक्स'  THEN 'Complex'
      WHEN 'रेसिडेन्सी'  THEN 'Residency'
      WHEN 'रेसीडेन्सी' THEN 'Residency'
      WHEN 'हाइट्स'      THEN 'Heights'
      WHEN 'हाईट्स'      THEN 'Heights'
      WHEN 'टॉवर'        THEN 'Tower'
      WHEN 'टॉवर्स'       THEN 'Towers'
      WHEN 'एन्क्लेव्ह'   THEN 'Enclave'
      WHEN 'चाळ'         THEN 'Chawl'
      WHEN 'संकुल'       THEN 'Sankul'
      WHEN 'आर्केड'      THEN 'Arcade'
      WHEN 'प्लाझा'      THEN 'Plaza'
      WHEN 'टेरेस'       THEN 'Terrace'
      WHEN 'निवास'       THEN 'Niwas'
      WHEN 'सदन'         THEN 'Sadan'
      WHEN 'भवन'         THEN 'Bhavan'
      WHEN 'विहार'       THEN 'Vihar'
      WHEN 'धाम'         THEN 'Dham'
      WHEN 'कुंज'        THEN 'Kunj'
      WHEN 'निकेतन'      THEN 'Niketan'
      WHEN 'पॅलेस'       THEN 'Palace'
      WHEN 'सहकारी'      THEN 'Sahakari'
      WHEN 'गृहनिर्माण'  THEN 'Grihanirman'
      WHEN 'हाऊसिंग'     THEN 'Housing'
      WHEN 'हौसिंग'      THEN 'Housing'
      WHEN 'को-ऑप'       THEN 'Co-op'
      WHEN 'नगर'         THEN 'Nagar'
      WHEN 'साई'         THEN 'Sai'
      WHEN 'सांई'        THEN 'Sai'
      WHEN 'श्री'        THEN 'Shri'
      WHEN 'संत'         THEN 'Sant'
      WHEN 'स्वामी'      THEN 'Swami'
      WHEN 'शिवाजी'      THEN 'Shivaji'
      WHEN 'छत्रपती'    THEN 'Chhatrapati'
      WHEN 'आंबेडकर'     THEN 'Ambedkar'
      WHEN 'महात्मा'     THEN 'Mahatma'
      WHEN 'लोकमान्य'    THEN 'Lokmanya'
      WHEN 'गणेश'        THEN 'Ganesh'
      WHEN 'शांती'       THEN 'Shanti'
      WHEN 'लक्ष्मी'     THEN 'Lakshmi'
      WHEN 'महालक्ष्मी' THEN 'Mahalaxmi'
      WHEN 'लक्ष्मीनारायण' THEN 'Laxminarayan'
      ELSE NULL
    END;

    IF v_mapped IS NOT NULL THEN
      v_out := v_out || v_mapped;
      CONTINUE;
    END IF;

    -- Character-by-character Devanagari transliteration
    v_w := '';
    v_len := pg_catalog.char_length(v_tok);
    v_idx := 1;
    WHILE v_idx <= v_len LOOP
      v_ch := pg_catalog.substr(v_tok, v_idx, 1);
      v_next := CASE WHEN v_idx < v_len THEN pg_catalog.substr(v_tok, v_idx + 1, 1) ELSE '' END;
      v_cp := pg_catalog.ascii(v_ch);
      v_next_cp := CASE WHEN v_next <> '' THEN pg_catalog.ascii(v_next) ELSE 0 END;

      IF v_cp < 2304 OR v_cp > 2431 THEN
        v_w := v_w || v_ch;
        v_idx := v_idx + 1;
        CONTINUE;
      END IF;

      -- Handle special conjuncts क्ष and ज्ञ cleanly
      IF v_ch = 'क' AND v_next = '्' AND pg_catalog.substr(v_tok, v_idx + 2, 1) = 'ष' THEN
        v_w := v_w || 'ksh';
        v_idx := v_idx + 3;
        IF v_idx <= v_len AND pg_catalog.ascii(pg_catalog.substr(v_tok, v_idx, 1)) BETWEEN 2366 AND 2381 THEN
          NULL;
        ELSIF v_idx <= v_len THEN
          v_w := v_w || 'a';
        END IF;
        CONTINUE;
      END IF;
      IF v_ch = 'ज' AND v_next = '्' AND pg_catalog.substr(v_tok, v_idx + 2, 1) = 'ञ' THEN
        v_w := v_w || 'dny';
        v_idx := v_idx + 3;
        IF v_idx <= v_len AND pg_catalog.ascii(pg_catalog.substr(v_tok, v_idx, 1)) BETWEEN 2366 AND 2381 THEN
          NULL;
        ELSIF v_idx <= v_len THEN
          v_w := v_w || 'a';
        END IF;
        CONTINUE;
      END IF;

      v_cons := CASE v_ch
        WHEN 'क' THEN 'k'  WHEN 'ख' THEN 'kh' WHEN 'ग' THEN 'g'  WHEN 'घ' THEN 'gh' WHEN 'ङ' THEN 'n'
        WHEN 'च' THEN 'ch' WHEN 'छ' THEN 'chh' WHEN 'ज' THEN 'j' WHEN 'झ' THEN 'jh' WHEN 'ञ' THEN 'n'
        WHEN 'ट' THEN 't'  WHEN 'ठ' THEN 'th' WHEN 'ड' THEN 'd'  WHEN 'ढ' THEN 'dh' WHEN 'ण' THEN 'n'
        WHEN 'त' THEN 't'  WHEN 'थ' THEN 'th' WHEN 'द' THEN 'd'  WHEN 'ध' THEN 'dh' WHEN 'न' THEN 'n'
        WHEN 'प' THEN 'p'  WHEN 'फ' THEN 'ph' WHEN 'ब' THEN 'b'  WHEN 'भ' THEN 'bh' WHEN 'म' THEN 'm'
        WHEN 'य' THEN 'y'  WHEN 'र' THEN 'r'  WHEN 'ल' THEN 'l'  WHEN 'ळ' THEN 'l'  WHEN 'व' THEN 'v'
        WHEN 'श' THEN 'sh' WHEN 'ष' THEN 'sh' WHEN 'स' THEN 's'  WHEN 'ह' THEN 'h'
        ELSE NULL
      END;
      v_is_c := (v_cons IS NOT NULL);

      IF v_is_c THEN
        v_w := v_w || v_cons;
        -- Append inherent 'a' only when next char is another consonant/independent char (not matra/halant/end)
        IF v_next <> '' AND NOT (v_next_cp BETWEEN 2366 AND 2381) AND v_next_cp NOT IN (2306, 2307) THEN
          IF (v_next_cp BETWEEN 2304 AND 2431) THEN
            v_w := v_w || 'a';
          END IF;
        END IF;
        v_idx := v_idx + 1;
        CONTINUE;
      END IF;

      v_matra := CASE v_ch
        WHEN 'अ' THEN 'a'   WHEN 'आ' THEN 'a'   WHEN 'इ' THEN 'i'   WHEN 'ई' THEN 'i'
        WHEN 'उ' THEN 'u'   WHEN 'ऊ' THEN 'u'   WHEN 'ऋ' THEN 'ru'  WHEN 'ए' THEN 'e'
        WHEN 'ऐ' THEN 'ai'  WHEN 'ओ' THEN 'o'   WHEN 'औ' THEN 'au'  WHEN 'ऑ' THEN 'o'
        WHEN 'ॲ' THEN 'a'   WHEN 'ऍ' THEN 'a'
        WHEN 'ा' THEN 'a'   WHEN 'ि' THEN 'i'   WHEN 'ी' THEN 'i'
        WHEN 'ु' THEN 'u'   WHEN 'ू' THEN 'u'   WHEN 'ृ' THEN 'ru'
        WHEN 'े' THEN 'e'   WHEN 'ै' THEN 'ai'  WHEN 'ो' THEN 'o'   WHEN 'ौ' THEN 'au'
        WHEN 'ॅ' THEN 'a'   WHEN 'ॉ' THEN 'o'
        WHEN 'ं' THEN 'n'   WHEN 'ः' THEN 'h'   WHEN 'ँ' THEN 'n'   WHEN '्' THEN ''
        ELSE ''
      END;
      v_w := v_w || v_matra;
      v_idx := v_idx + 1;
    END LOOP;

    v_w := pg_catalog.btrim(v_w);
    IF v_w <> '' THEN
      -- Normalize compound "...nagar" suffixes cleanly
      v_w := pg_catalog.regexp_replace(v_w, 'nagar$', ' Nagar', 'i');
      v_out := v_out || pg_catalog.initcap(v_w);
    END IF;
  END LOOP;

  RETURN pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.array_to_string(v_out, ' '), '\s+', ' ', 'g'));
END;
$dev_to_lat$;

-- Update Nagar resolver: keep label_en strictly English & merge Marathi-only into canonical keys
CREATE OR REPLACE FUNCTION public._resolve_voter_nagar_bucket(
  p_nagar   TEXT,
  p_addr_mr TEXT,
  p_addr_en TEXT
)
RETURNS TABLE (
  nagar_key TEXT,
  label_mr  TEXT,
  label_en  TEXT
)
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $resolve_nagar$
DECLARE
  v_explicit  TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_nagar, '')), '');
  v_en        TEXT;
  v_mr        TEXT;
  v_key       TEXT;
BEGIN
  IF v_explicit IS NOT NULL AND pg_catalog.lower(v_explicit) NOT IN ('others', 'na', 'n/a', 'nil', 'none', '-') THEN
    IF v_explicit ~ '[ऀ-ॿ]' THEN
      v_mr := COALESCE(public._extract_nagar_from_mr(p_addr_mr), v_explicit);
      v_en := public._extract_nagar_from_en(p_addr_en);
      IF v_en IS NULL THEN
        v_en := NULLIF(public._devanagari_to_latin(v_mr), '');
      END IF;
    ELSE
      v_en := pg_catalog.initcap(v_explicit);
      v_mr := COALESCE(public._extract_nagar_from_mr(p_addr_mr), v_en);
    END IF;
  ELSE
    v_en := public._extract_nagar_from_en(p_addr_en);
    IF v_en IS NULL THEN
      v_en := public._extract_nagar_from_en(p_addr_mr);
    END IF;
    v_mr := public._extract_nagar_from_mr(p_addr_mr);
    IF v_en IS NULL AND v_mr IS NOT NULL THEN
      v_en := NULLIF(public._devanagari_to_latin(v_mr), '');
    END IF;
  END IF;

  IF v_en IS NOT NULL AND v_en ~ '[ऀ-ॿ]' THEN
    v_en := NULLIF(public._devanagari_to_latin(v_en), '');
  END IF;

  IF COALESCE(pg_catalog.btrim(COALESCE(v_en, v_mr)), '') = '' THEN
    RETURN;
  END IF;

  -- Canonical Latin bucket key merges English + Marathi variants into ONE bucket
  v_key := pg_catalog.lower(pg_catalog.btrim(COALESCE(v_en, v_mr)));
  v_key := pg_catalog.regexp_replace(v_key, '\s+(nagar|नगर)$', '\1');
  v_key := pg_catalog.regexp_replace(v_key, '\s+', ' ', 'g');

  IF v_key = '' OR v_key IN ('nagar', 'नगर', 'others') THEN
    RETURN;
  END IF;

  nagar_key := v_key;
  label_en  := COALESCE(NULLIF(v_en, ''), v_mr);
  label_mr  := COALESCE(v_mr, label_en);
  RETURN NEXT;
END;
$resolve_nagar$;

-- Update Society resolver: keep label_en strictly English & merge Marathi-only into canonical keys
CREATE OR REPLACE FUNCTION public._resolve_voter_society_bucket(
  p_society TEXT,
  p_addr_mr TEXT,
  p_addr_en TEXT
)
RETURNS TABLE (
  society_key TEXT,
  label_mr    TEXT,
  label_en    TEXT
)
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $resolve_soc$
DECLARE
  v_explicit  TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_society, '')), '');
  v_en        TEXT;
  v_mr        TEXT;
  v_key       TEXT;
BEGIN
  IF v_explicit IS NOT NULL AND pg_catalog.lower(v_explicit) NOT IN ('others', 'na', 'n/a', 'nil', 'none', '-') THEN
    IF v_explicit ~ '[ऀ-ॿ]' THEN
      v_mr := COALESCE(public._extract_society_from_mr(p_addr_mr), v_explicit);
      v_en := public._extract_society_from_en(p_addr_en);
      IF v_en IS NULL THEN
        v_en := NULLIF(public._devanagari_to_latin(v_mr), '');
      END IF;
    ELSE
      v_en := pg_catalog.initcap(v_explicit);
      v_mr := COALESCE(public._extract_society_from_mr(p_addr_mr), v_en);
    END IF;
  ELSE
    v_en := public._extract_society_from_en(p_addr_en);
    IF v_en IS NULL THEN
      v_en := public._extract_society_from_en(p_addr_mr);
    END IF;
    v_mr := public._extract_society_from_mr(p_addr_mr);
    IF v_en IS NULL AND v_mr IS NOT NULL THEN
      v_en := NULLIF(public._devanagari_to_latin(v_mr), '');
    END IF;
  END IF;

  IF v_en IS NOT NULL AND v_en ~ '[ऀ-ॿ]' THEN
    v_en := NULLIF(public._devanagari_to_latin(v_en), '');
  END IF;

  IF COALESCE(pg_catalog.btrim(COALESCE(v_en, v_mr)), '') = '' THEN
    RETURN;
  END IF;

  v_key := pg_catalog.lower(pg_catalog.regexp_replace(COALESCE(v_en, v_mr), '[.,/\-]+', ' ', 'g'));
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(v_key, '\s+', ' ', 'g'));
  v_key := pg_catalog.regexp_replace(v_key, '\mbldg\M', 'building', 'g');
  v_key := pg_catalog.regexp_replace(v_key, '\m(apts?|apartments)\M', 'apartment', 'g');
  v_key := pg_catalog.regexp_replace(v_key, '\msoc\M', 'society', 'g');
  v_key := pg_catalog.regexp_replace(v_key, '\mtowers\M', 'tower', 'g');

  IF v_key = '' OR v_key IN ('others', 'society', 'building', 'apartment', 'imarat') THEN
    RETURN;
  END IF;

  society_key := v_key;
  label_en    := COALESCE(NULLIF(v_en, ''), v_mr);
  label_mr    := COALESCE(v_mr, label_en);
  RETURN NEXT;
END;
$resolve_soc$;

-- Update Nagar rebuilder to prefer genuine ASCII English labels for label_en and Devanagari for label_mr
CREATE OR REPLACE FUNCTION public._rebuild_tenant_nagar_groups(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $rebuild_nagar$
DECLARE
  v_bucket_count BIGINT := 0;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  DELETE FROM public.voter_nagar_members WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_nagar_groups WHERE tenant_id = p_tenant_id;

  DROP TABLE IF EXISTS pg_temp._tmp_vn;
  CREATE TEMP TABLE _tmp_vn ON COMMIT DROP AS
  SELECT
    p_tenant_id AS tenant_id,
    v.id AS voter_id,
    COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') AS part_no,
    r.nagar_key,
    r.label_mr,
    r.label_en,
    (
      r.label_en ~ '[A-Za-z]' AND r.label_en !~ '[ऀ-ॿ]'
      AND (
        COALESCE(v.v_address_l1, '') ~ '[A-Za-z]'
        OR (COALESCE(v.nagar, '') ~ '[A-Za-z]' AND COALESCE(v.nagar, '') !~ '[ऀ-ॿ]')
      )
    ) AS has_native_en,
    (v.has_voted IS TRUE OR v.favor_status = 'voted') AS is_voted
  FROM public.voters v
  CROSS JOIN LATERAL public._resolve_voter_nagar_bucket(v.nagar, v.v_address, v.v_address_l1) r
  WHERE v.tenant_id = p_tenant_id;

  INSERT INTO public.voter_nagar_members (tenant_id, voter_id, nagar_key, part_no)
  SELECT tenant_id, voter_id, nagar_key, part_no
  FROM _tmp_vn;

  INSERT INTO public.voter_nagar_groups (
    tenant_id, nagar_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    nagar_key,
    part_no,
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN label_mr ~ '[ऀ-ॿ]' THEN label_mr END) COLLATE "C"), ''),
      pg_catalog.max(label_mr COLLATE "C")
    ),
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN has_native_en AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      NULLIF(pg_catalog.max((CASE WHEN label_en ~ '[A-Za-z]' AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      pg_catalog.max(label_en COLLATE "C")
    ),
    pg_catalog.count(*)::integer,
    pg_catalog.count(CASE WHEN is_voted THEN 1 END)::integer,
    1,
    pg_catalog.now()
  FROM _tmp_vn
  GROUP BY nagar_key, part_no;

  INSERT INTO public.voter_nagar_groups (
    tenant_id, nagar_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    nagar_key,
    'ALL'::text,
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN label_mr ~ '[ऀ-ॿ]' THEN label_mr END) COLLATE "C"), ''),
      pg_catalog.max(label_mr COLLATE "C")
    ),
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN has_native_en AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      NULLIF(pg_catalog.max((CASE WHEN label_en ~ '[A-Za-z]' AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      pg_catalog.max(label_en COLLATE "C")
    ),
    pg_catalog.count(*)::integer,
    pg_catalog.count(CASE WHEN is_voted THEN 1 END)::integer,
    pg_catalog.count(DISTINCT part_no)::integer,
    pg_catalog.now()
  FROM _tmp_vn
  GROUP BY nagar_key;

  GET DIAGNOSTICS v_bucket_count = ROW_COUNT;
  RETURN v_bucket_count;
END;
$rebuild_nagar$;

-- Update Society rebuilder to prefer genuine ASCII English labels for label_en and Devanagari for label_mr
CREATE OR REPLACE FUNCTION public._rebuild_tenant_society_groups(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $rebuild_soc$
DECLARE
  v_bucket_count BIGINT := 0;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  DELETE FROM public.voter_society_members WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_society_groups WHERE tenant_id = p_tenant_id;

  DROP TABLE IF EXISTS pg_temp._tmp_vs;
  CREATE TEMP TABLE _tmp_vs ON COMMIT DROP AS
  SELECT
    p_tenant_id AS tenant_id,
    v.id AS voter_id,
    COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') AS part_no,
    r.society_key,
    r.label_mr,
    r.label_en,
    (
      r.label_en ~ '[A-Za-z]' AND r.label_en !~ '[ऀ-ॿ]'
      AND (
        COALESCE(v.v_address_l1, '') ~ '[A-Za-z]'
        OR (COALESCE(v.society, '') ~ '[A-Za-z]' AND COALESCE(v.society, '') !~ '[ऀ-ॿ]')
      )
    ) AS has_native_en,
    (v.has_voted IS TRUE OR v.favor_status = 'voted') AS is_voted
  FROM public.voters v
  CROSS JOIN LATERAL public._resolve_voter_society_bucket(v.society, v.v_address, v.v_address_l1) r
  WHERE v.tenant_id = p_tenant_id;

  INSERT INTO public.voter_society_members (tenant_id, voter_id, society_key, part_no)
  SELECT tenant_id, voter_id, society_key, part_no
  FROM _tmp_vs;

  INSERT INTO public.voter_society_groups (
    tenant_id, society_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    society_key,
    part_no,
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN label_mr ~ '[ऀ-ॿ]' THEN label_mr END) COLLATE "C"), ''),
      pg_catalog.max(label_mr COLLATE "C")
    ),
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN has_native_en AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      NULLIF(pg_catalog.max((CASE WHEN label_en ~ '[A-Za-z]' AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      pg_catalog.max(label_en COLLATE "C")
    ),
    pg_catalog.count(*)::integer,
    pg_catalog.count(CASE WHEN is_voted THEN 1 END)::integer,
    1,
    pg_catalog.now()
  FROM _tmp_vs
  GROUP BY society_key, part_no;

  INSERT INTO public.voter_society_groups (
    tenant_id, society_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    society_key,
    'ALL'::text,
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN label_mr ~ '[ऀ-ॿ]' THEN label_mr END) COLLATE "C"), ''),
      pg_catalog.max(label_mr COLLATE "C")
    ),
    COALESCE(
      NULLIF(pg_catalog.max((CASE WHEN has_native_en AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      NULLIF(pg_catalog.max((CASE WHEN label_en ~ '[A-Za-z]' AND label_en !~ '[ऀ-ॿ]' THEN label_en END) COLLATE "C"), ''),
      pg_catalog.max(label_en COLLATE "C")
    ),
    pg_catalog.count(*)::integer,
    pg_catalog.count(CASE WHEN is_voted THEN 1 END)::integer,
    pg_catalog.count(DISTINCT part_no)::integer,
    pg_catalog.now()
  FROM _tmp_vs
  GROUP BY society_key;

  GET DIAGNOSTICS v_bucket_count = ROW_COUNT;
  RETURN v_bucket_count;
END;
$rebuild_soc$;

REVOKE ALL ON FUNCTION public._rebuild_tenant_nagar_groups(UUID) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public._rebuild_tenant_society_groups(UUID) FROM PUBLIC, anon, authenticated, service_role;

-- Rebuild both tables immediately for the active default tenant
SELECT
  public._rebuild_tenant_nagar_groups('00000000-0000-4000-8000-000000000001'::uuid) AS rebuilt_nagars,
  public._rebuild_tenant_society_groups('00000000-0000-4000-8000-000000000001'::uuid) AS rebuilt_societies;

NOTIFY pgrst, 'reload schema';
