-- ============================================================================
-- Nagar-Wise Address Bucketing & Fast Precomputed Tables (`voter_nagar_groups`)
--
-- Mirrors the `voter_family_groups` bucket architecture for `Nagar Wise`:
--   1. Scans every voter's explicit `nagar` and address columns (`v_address_l1`,
--      `v_address`) to extract `<Locality> Nagar` / `<Locality>nagar` /
--      `<नाव> नगर` / `<नाव>नगर` (filtering out municipal/road noise like
--      `Nagar Road`, `Nagar Palika`, `Nagar Parishad`, `Mahanagar`, etc.).
--   2. Merges case and spacing variants (e.g. "Ganesh Nagar", "ganesh nagar",
--      "Ganeshnagar") into one canonical `nagar_key` bucket while retaining
--      English and Devanagari display labels (`label_en`, `label_mr`).
--   3. Populates `public.voter_nagar_groups` ('ALL' + per-booth `part_no`) and
--      `public.voter_nagar_members` for instant cursor-paginated bucket browsing
--      and per-bucket paginated voter lists.
--   4. Updates `_extract_voter_group_keys` so `voter_group_summaries` ('nagar')
--      also reflects address-extracted Nagars for Advanced Search filters.
-- ============================================================================

-- 1. Extract English Nagar from address text
CREATE OR REPLACE FUNCTION public._extract_nagar_from_en(p_addr TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $extract_en$
DECLARE
  v_segs   TEXT[];
  v_seg    TEXT;
  v_clean  TEXT;
  v_upto   TEXT;
  v_toks   TEXT[];
  v_ntoks  INTEGER;
  v_last   TEXT;
  v_stem   TEXT;
  v_chosen TEXT[];
  v_i      INTEGER;
  v_tok    TEXT;
  v_tl     TEXT;
  v_stops  TEXT[] := ARRAY[
    'near','opp','opposite','behind','bhd','beside','front','infront','at','post','tal','taluka',
    'dist','district','pin','pincode','no','num','number','sr','sno','hno','house','flat','room',
    'plot','survey','door','ward','booth','part','sec','sector','block','phase','lane','gali',
    'galli','road','rd','marg','street','st','chowk','chawk','mandir','temple','masjid','church',
    'school','college','hospital','society','soc','apt','apartment','bldg','building','chawl',
    'niwas','sadan','bhavan','tower','complex','colony','area','layout','extension','ext','extn',
    'pune','mumbai','thane','nashik','nagpur','goa','maharashtra','india','of','the','and','in',
    'palika','parishad','nigam','panchayat','sevak','mahanagar','upnagar','zopadpatti'
  ];
  v_multi  TEXT[] := ARRAY[
    'sai','sri','shri','shree','sant','sadguru','swami','dr','late','chhatrapati','mahatma',
    'sardar','netaji','veer','lokmanya','babasaheb','pandit','indira','rajiv','sanjay','subhash',
    'lal','bahadur','bhagat','chandra','ram','krishna','shiv','shiva','jai','om','new','old',
    'nav','nava','east','west','north','south','upper','lower','bal','baba','mata','mauli',
    'gautam','ambedkar','mahavir','gyaneshwar','dnyaneshwar','tukaram','namdeo','jyotiba','phule',
    'vidya','shanti','anand','prem','azad','tilak','gandhi','nehru','patel','bose','shivaji'
  ];
BEGIN
  IF p_addr IS NULL OR pg_catalog.btrim(p_addr) = '' THEN
    RETURN NULL;
  END IF;

  v_segs := pg_catalog.regexp_split_to_array(pg_catalog.btrim(p_addr), '[,;\|\r\n]+');
  FOR v_i IN 1..COALESCE(pg_catalog.array_length(v_segs, 1), 0) LOOP
    v_seg := pg_catalog.btrim(v_segs[v_i]);
    IF v_seg = '' THEN
      CONTINUE;
    END IF;

    -- Strip municipal / road phrases starting with "Nagar ..."
    v_clean := pg_catalog.regexp_replace(
      v_seg,
      '\m(maha\s*nagar|up\s*nagar|nagar\s+(road|rd|marg|palika|parishad|nigam|panchayat|sevak|bhavan))\M',
      ' ',
      'gi'
    );

    -- Capture substring from start of segment up to token ending in "nagar"
    v_upto := (pg_catalog.regexp_match(v_clean, '^(.*?\m[A-Za-z]*nagar)\M', 'i'))[1];
    IF v_upto IS NULL OR pg_catalog.btrim(v_upto) = '' THEN
      CONTINUE;
    END IF;

    SELECT ARRAY(
      SELECT m[1]
      FROM pg_catalog.regexp_matches(v_upto, '([A-Za-z0-9./''-]+)', 'g') AS m
    ) INTO v_toks;

    v_ntoks := COALESCE(pg_catalog.array_length(v_toks, 1), 0);
    IF v_ntoks = 0 THEN
      CONTINUE;
    END IF;

    v_last := v_toks[v_ntoks];
    IF pg_catalog.lower(v_last) = 'nagar' THEN
      v_chosen := ARRAY[]::text[];
      FOR j IN REVERSE (v_ntoks - 1)..1 LOOP
        v_tok := v_toks[j];
        v_tl := pg_catalog.regexp_replace(pg_catalog.lower(v_tok), '[^a-z]', '', 'g');
        IF v_tl = '' OR v_tok ~ '[0-9]' OR pg_catalog.strpos(v_tok, '/') > 0 OR pg_catalog.strpos(v_tok, '.') > 0 THEN
          EXIT;
        END IF;
        IF v_tl = ANY(v_stops) THEN
          EXIT;
        END IF;
        v_chosen := ARRAY[v_tok] || v_chosen;
        IF pg_catalog.array_length(v_chosen, 1) >= 3 THEN
          EXIT;
        END IF;
        IF pg_catalog.array_length(v_chosen, 1) >= 2 AND NOT (v_tl = ANY(v_multi)) THEN
          EXIT;
        END IF;
      END LOOP;

      IF COALESCE(pg_catalog.array_length(v_chosen, 1), 0) > 0 THEN
        RETURN pg_catalog.initcap(pg_catalog.array_to_string(v_chosen, ' ') || ' Nagar');
      END IF;
    ELSE
      v_stem := pg_catalog.regexp_replace(pg_catalog.lower(v_last), 'nagar$', '', 'i');
      IF pg_catalog.length(v_stem) >= 2 AND NOT (v_stem = ANY(v_stops)) THEN
        RETURN pg_catalog.initcap(v_last);
      END IF;
    END IF;
  END LOOP;

  RETURN NULL;
END;
$extract_en$;

-- 2. Extract Devanagari (Marathi/Hindi) Nagar from address text
CREATE OR REPLACE FUNCTION public._extract_nagar_from_mr(p_addr TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $extract_mr$
DECLARE
  v_segs   TEXT[];
  v_seg    TEXT;
  v_clean  TEXT;
  v_pos    INTEGER;
  v_upto   TEXT;
  v_toks   TEXT[];
  v_ntoks  INTEGER;
  v_last   TEXT;
  v_stem   TEXT;
  v_chosen TEXT[];
  v_tok    TEXT;
  v_stops  TEXT[] := ARRAY[
    'जवळ','मागे','समोर','पाशी','जवळच','रोड','रस्ता','मार्ग','गल्ली','लेन','चौक','मंदीर','मंदिर',
    'शाळा','विद्यालय','कॉलेज','हॉस्पिटल','रुग्णालय','सोसायटी','अपार्टमेंट','इमारत','चाळ','निवास',
    'सदन','भवन','टॉवर','कॉम्प्लेक्स','कॉलनी','भाग','वॉर्ड','प्रभाग','बूथ','घर','फ्लॅट','रूम','खोली',
    'प्लॉट','क्र','नं','नंबर','स','पुणे','मुंबई','ठाणे','नाशिक','नागपूर','गोवा','महाराष्ट्र',
    'पालिका','परिषद','निगम','पंचायत','सेवक','महानगर','उपनगर','झोपडपट्टी','आणि','व','मध्ये','येथे',
    'पास','के','सामने','पीछे','गली'
  ];
  v_multi  TEXT[] := ARRAY[
    'साई','सांई','श्री','संत','सद्गुरू','स्वामी','डॉ','कै','छत्रपती','महात्मा','सरदार','नेताजी',
    'वीर','लोकमान्य','बाबासाहेब','पंडित','इंदिरा','राजीव','संजय','सुभाष','लाल','बहादूर','भगत',
    'चंद्र','राम','कृष्ण','शिव','शिवा','जय','ओम','नवीन','जुने','नव','पूर्व','पश्चिम','उत्तर',
    'दक्षिण','बाबा','माता','माऊली','गौतम','आंबेडकर','महावीर','ज्ञानेश्वर','तुकाराम','नामदेव',
    'ज्योतिबा','फुले','विद्या','शांती','आनंद','प्रेम','आझाद','टिळक','गांधी','नेहरू','पटेल','बोस','शिवाजी'
  ];
BEGIN
  IF p_addr IS NULL OR pg_catalog.btrim(p_addr) = '' THEN
    RETURN NULL;
  END IF;

  v_segs := pg_catalog.regexp_split_to_array(pg_catalog.btrim(p_addr), '[,;\|\r\n]+');
  FOR v_i IN 1..COALESCE(pg_catalog.array_length(v_segs, 1), 0) LOOP
    v_seg := pg_catalog.btrim(v_segs[v_i]);
    IF v_seg = '' THEN
      CONTINUE;
    END IF;

    v_clean := pg_catalog.regexp_replace(
      v_seg,
      '(महानगर|महानगरपालिका|उपनगर|नगर\s*(रोड|रस्ता|मार्ग|पालिका|परिषद|निगम|पंचायत|सेवक|भवन))',
      ' ',
      'g'
    );

    v_pos := pg_catalog.strpos(v_clean, 'नगर');
    IF v_pos <= 0 THEN
      CONTINUE;
    END IF;

    -- Slice up to the end of the token containing 'नगर'
    v_upto := pg_catalog.btrim(pg_catalog.substr(v_clean, 1, v_pos + pg_catalog.length('नगर') - 1));
    v_toks := pg_catalog.string_to_array(pg_catalog.regexp_replace(v_upto, '\s+', ' ', 'g'), ' ');
    v_ntoks := COALESCE(pg_catalog.array_length(v_toks, 1), 0);
    IF v_ntoks = 0 THEN
      CONTINUE;
    END IF;

    v_last := pg_catalog.btrim(v_toks[v_ntoks], ' .,-/');
    IF v_last = 'नगर' THEN
      v_chosen := ARRAY[]::text[];
      FOR j IN REVERSE (v_ntoks - 1)..1 LOOP
        v_tok := pg_catalog.btrim(v_toks[j], ' .,-/');
        IF v_tok = '' OR v_tok ~ '[0-9०-९]' OR pg_catalog.strpos(v_tok, '/') > 0 THEN
          EXIT;
        END IF;
        IF v_tok = ANY(v_stops) THEN
          EXIT;
        END IF;
        v_chosen := ARRAY[v_tok] || v_chosen;
        IF pg_catalog.array_length(v_chosen, 1) >= 3 THEN
          EXIT;
        END IF;
        IF pg_catalog.array_length(v_chosen, 1) >= 2 AND NOT (v_tok = ANY(v_multi)) THEN
          EXIT;
        END IF;
      END LOOP;

      IF COALESCE(pg_catalog.array_length(v_chosen, 1), 0) > 0 THEN
        RETURN pg_catalog.array_to_string(v_chosen, ' ') || ' नगर';
      END IF;
    ELSIF v_last LIKE '%नगर' THEN
      v_stem := pg_catalog.regexp_replace(v_last, 'नगर$', '');
      IF pg_catalog.length(v_stem) >= 2 AND NOT (v_stem = ANY(v_stops)) THEN
        RETURN v_last;
      END IF;
    END IF;
  END LOOP;

  RETURN NULL;
END;
$extract_mr$;

-- 3. Unified canonical Nagar resolver for a voter row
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
  v_explicit TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_nagar, '')), '');
  v_en       TEXT;
  v_mr       TEXT;
  v_base     TEXT;
  v_key      TEXT;
BEGIN
  IF v_explicit IS NOT NULL AND pg_catalog.lower(v_explicit) NOT IN ('others', 'na', 'n/a', 'nil', 'none', '-') THEN
    v_en := v_explicit;
    v_mr := COALESCE(public._extract_nagar_from_mr(p_addr_mr), v_explicit);
  ELSE
    v_en := public._extract_nagar_from_en(p_addr_en);
    IF v_en IS NULL THEN
      v_en := public._extract_nagar_from_en(p_addr_mr);
    END IF;
    v_mr := public._extract_nagar_from_mr(p_addr_mr);
  END IF;

  v_base := COALESCE(v_en, v_mr);
  IF v_base IS NULL OR pg_catalog.btrim(v_base) = '' THEN
    RETURN;
  END IF;

  -- Merge spacing variants ("Ganesh Nagar" == "Ganeshnagar") into one canonical key
  v_key := pg_catalog.lower(pg_catalog.btrim(v_base));
  v_key := pg_catalog.regexp_replace(v_key, '\s+(nagar|नगर)$', '\1');
  v_key := pg_catalog.regexp_replace(v_key, '\s+', ' ', 'g');

  IF v_key = '' OR v_key IN ('nagar', 'नगर', 'others') THEN
    RETURN;
  END IF;

  nagar_key := v_key;
  label_en  := COALESCE(v_en, v_mr);
  label_mr  := COALESCE(v_mr, v_en);
  RETURN NEXT;
END;
$resolve_nagar$;

-- 4. Precomputed Nagar Bucket Tables + Indexes + RLS
CREATE TABLE IF NOT EXISTS public.voter_nagar_groups (
  tenant_id    UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  nagar_key    TEXT NOT NULL,
  part_no      TEXT NOT NULL,
  label_mr     TEXT NOT NULL,
  label_en     TEXT NOT NULL,
  voter_count  INTEGER NOT NULL DEFAULT 0,
  voted_count  INTEGER NOT NULL DEFAULT 0,
  booth_count  INTEGER NOT NULL DEFAULT 1,
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  PRIMARY KEY (tenant_id, part_no, nagar_key)
);

CREATE TABLE IF NOT EXISTS public.voter_nagar_members (
  tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  voter_id  UUID NOT NULL,
  nagar_key TEXT NOT NULL,
  part_no   TEXT NOT NULL,
  PRIMARY KEY (tenant_id, voter_id)
);

CREATE INDEX IF NOT EXISTS idx_vng_tenant_part_browse
  ON public.voter_nagar_groups (tenant_id, part_no, voter_count DESC, nagar_key ASC);

CREATE INDEX IF NOT EXISTS idx_vng_label_en_trgm
  ON public.voter_nagar_groups USING gin (label_en gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vng_label_mr_trgm
  ON public.voter_nagar_groups USING gin (label_mr gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vnm_tenant_nagar_part
  ON public.voter_nagar_members (tenant_id, nagar_key, part_no, voter_id);

ALTER TABLE public.voter_nagar_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_nagar_members ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS vng_select ON public.voter_nagar_groups;
CREATE POLICY vng_select ON public.voter_nagar_groups FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

DROP POLICY IF EXISTS vnm_select ON public.voter_nagar_members;
CREATE POLICY vnm_select ON public.voter_nagar_members FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

GRANT SELECT ON public.voter_nagar_groups, public.voter_nagar_members TO authenticated;

-- 5. Fast Set-Based Nagar Bucket Rebuilder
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
    (v.has_voted IS TRUE OR v.favor_status = 'voted') AS is_voted
  FROM public.voters v
  CROSS JOIN LATERAL public._resolve_voter_nagar_bucket(v.nagar, v.v_address, v.v_address_l1) r
  WHERE v.tenant_id = p_tenant_id;

  INSERT INTO public.voter_nagar_members (tenant_id, voter_id, nagar_key, part_no)
  SELECT tenant_id, voter_id, nagar_key, part_no
  FROM _tmp_vn;

  -- Per-booth bucket rows
  INSERT INTO public.voter_nagar_groups (
    tenant_id, nagar_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    nagar_key,
    part_no,
    pg_catalog.max(label_mr),
    pg_catalog.max(label_en COLLATE "C"),
    pg_catalog.count(*)::integer,
    pg_catalog.count(CASE WHEN is_voted THEN 1 END)::integer,
    1,
    pg_catalog.now()
  FROM _tmp_vn
  GROUP BY nagar_key, part_no;

  -- Consolidated 'ALL' booth bucket rows
  INSERT INTO public.voter_nagar_groups (
    tenant_id, nagar_key, part_no, label_mr, label_en, voter_count, voted_count, booth_count, updated_at
  )
  SELECT
    p_tenant_id,
    nagar_key,
    'ALL'::text,
    pg_catalog.max(label_mr),
    pg_catalog.max(label_en COLLATE "C"),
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

REVOKE ALL ON FUNCTION public._rebuild_tenant_nagar_groups(UUID) FROM PUBLIC, anon, authenticated, service_role;

-- 6. Fast Cursor-Paginated Nagar Bucket Browser RPC
CREATE OR REPLACE FUNCTION public.get_tenant_nagar_groups(
  p_tenant_id    UUID,
  p_part_no      TEXT DEFAULT 'ALL',
  p_search       TEXT DEFAULT '',
  p_cursor_count BIGINT DEFAULT NULL,
  p_cursor_key   TEXT DEFAULT NULL,
  p_limit        INTEGER DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $get_nagars$
DECLARE
  v_part       TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_norm_part  TEXT := CASE WHEN pg_catalog.upper(v_part) = 'ALL' THEN 'ALL' ELSE v_part END;
  v_search     TEXT := pg_catalog.btrim(COALESCE(p_search, ''));
  v_clean      TEXT := pg_catalog.btrim(public.norm_person_text(v_search));
  v_w1         TEXT := '';
  v_w1_pfx     TEXT := '';
  v_is_digits  BOOLEAN := FALSE;
  v_is_epic    BOOLEAN := FALSE;
  v_limit      INTEGER := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 60);
  v_items      JSONB := '[]'::jsonb;
  v_total      BIGINT := 0;
  v_cnt        INTEGER := 0;
  v_last       JSONB;
BEGIN
  IF v_search = '' THEN
    SELECT pg_catalog.count(*)
    INTO v_total
    FROM public.voter_nagar_groups g
    WHERE g.tenant_id = p_tenant_id
      AND g.part_no = v_norm_part;

    SELECT COALESCE(
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'nagar_key', g.nagar_key,
          'part_no', g.part_no,
          'label_mr', g.label_mr,
          'label_en', g.label_en,
          'voter_count', g.voter_count,
          'voted_count', g.voted_count,
          'booth_count', g.booth_count
        )
        ORDER BY g.voter_count DESC, g.nagar_key ASC
      ),
      '[]'::jsonb
    )
    INTO v_items
    FROM (
      SELECT *
      FROM public.voter_nagar_groups g
      WHERE g.tenant_id = p_tenant_id
        AND g.part_no = v_norm_part
        AND (
          p_cursor_count IS NULL
          OR g.voter_count < p_cursor_count
          OR (g.voter_count = p_cursor_count AND g.nagar_key > COALESCE(p_cursor_key, ''))
        )
      ORDER BY g.voter_count DESC, g.nagar_key ASC
      LIMIT v_limit
    ) g;
  ELSE
    v_is_digits := (v_clean ~ '^\d+$');
    v_is_epic := (NOT v_is_digits AND v_search ~ '^[A-Za-z0-9]+$' AND v_search ~ '[A-Za-z]' AND v_search ~ '\d');
    IF v_clean <> '' THEN
      v_w1 := pg_catalog.split_part(v_clean, ' ', 1);
      v_w1_pfx := v_w1 || ' %';
    END IF;

    WITH direct_hits AS (
      SELECT g.nagar_key
      FROM public.voter_nagar_groups g
      WHERE g.tenant_id = p_tenant_id
        AND g.part_no = v_norm_part
        AND (
          g.label_en ILIKE '%' || v_search || '%'
          OR g.label_mr ILIKE '%' || v_search || '%'
          OR g.nagar_key ILIKE '%' || v_clean || '%'
        )
    ),
    voter_hits AS (
      SELECT DISTINCT vnm.nagar_key
      FROM public.voters v
      JOIN public.voter_nagar_members vnm
        ON vnm.tenant_id = p_tenant_id
       AND vnm.voter_id = v.id
      WHERE v.tenant_id = p_tenant_id
        AND (v_norm_part = 'ALL' OR vnm.part_no = v_norm_part)
        AND NOT EXISTS (SELECT 1 FROM direct_hits)
        AND (
          (v_is_digits AND (v.house_number ILIKE v_clean OR v.slnoinpart::text = v_clean OR v.mobile_number ILIKE '%' || v_clean || '%'))
          OR (v_is_epic AND v.epic_number ILIKE '%' || v_search || '%')
          OR (
            NOT v_is_digits AND NOT v_is_epic AND v_w1 <> '' AND (
              v.applicant_first_name ILIKE v_w1
              OR v.applicant_first_name ILIKE v_w1_pfx
              OR v.applicant_first_name_l1 ILIKE v_w1
              OR v.applicant_first_name_l1 ILIKE v_w1_pfx
              OR v.applicant_last_name ILIKE v_w1
              OR v.applicant_last_name_l1 ILIKE v_w1
            )
          )
        )
      LIMIT 120
    ),
    matched_keys AS (
      SELECT nagar_key FROM direct_hits
      UNION
      SELECT nagar_key FROM voter_hits
    ),
    filtered AS (
      SELECT g.*
      FROM matched_keys mk
      JOIN public.voter_nagar_groups g
        ON g.tenant_id = p_tenant_id
       AND g.part_no = v_norm_part
       AND g.nagar_key = mk.nagar_key
    )
    SELECT
      (SELECT pg_catalog.count(*) FROM filtered),
      COALESCE(
        (
          SELECT pg_catalog.jsonb_agg(
            pg_catalog.jsonb_build_object(
              'nagar_key', g.nagar_key,
              'part_no', g.part_no,
              'label_mr', g.label_mr,
              'label_en', g.label_en,
              'voter_count', g.voter_count,
              'voted_count', g.voted_count,
              'booth_count', g.booth_count
            )
            ORDER BY g.voter_count DESC, g.nagar_key ASC
          )
          FROM (
            SELECT *
            FROM filtered g
            WHERE p_cursor_count IS NULL
               OR g.voter_count < p_cursor_count
               OR (g.voter_count = p_cursor_count AND g.nagar_key > COALESCE(p_cursor_key, ''))
            ORDER BY g.voter_count DESC, g.nagar_key ASC
            LIMIT v_limit
          ) g
        ),
        '[]'::jsonb
      )
    INTO v_total, v_items;
  END IF;

  v_cnt := pg_catalog.jsonb_array_length(v_items);
  IF v_cnt > 0 THEN
    v_last := v_items -> (v_cnt - 1);
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'total_count', v_total,
    'next_cursor_count', CASE WHEN v_last IS NOT NULL THEN (v_last->>'voter_count')::bigint ELSE NULL END,
    'next_cursor_key', CASE WHEN v_last IS NOT NULL THEN v_last->>'nagar_key' ELSE NULL END
  );
END;
$get_nagars$;

REVOKE ALL ON FUNCTION public.get_tenant_nagar_groups(UUID, TEXT, TEXT, BIGINT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_nagar_groups(UUID, TEXT, TEXT, BIGINT, TEXT, INTEGER) TO authenticated;

-- 7. Paginated Voter List Inside a Selected Nagar Bucket
CREATE OR REPLACE FUNCTION public.get_tenant_nagar_voters(
  p_tenant_id UUID,
  p_nagar_key TEXT,
  p_part_no   TEXT DEFAULT 'ALL',
  p_search    TEXT DEFAULT '',
  p_offset    INTEGER DEFAULT 0,
  p_limit     INTEGER DEFAULT 50
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $get_nagar_voters$
DECLARE
  v_part      TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_norm_part TEXT := CASE WHEN pg_catalog.upper(v_part) = 'ALL' THEN 'ALL' ELSE v_part END;
  v_search    TEXT := pg_catalog.btrim(COALESCE(p_search, ''));
  v_offset    INTEGER := GREATEST(COALESCE(p_offset, 0), 0);
  v_limit     INTEGER := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100);
  v_items     JSONB := '[]'::jsonb;
  v_total     BIGINT := 0;
BEGIN
  WITH scoped AS (
    SELECT
      v.*,
      COALESCE(NULLIF(pg_catalog.regexp_replace(COALESCE(v.slnoinpart::text, ''), '\D', '', 'g'), '')::bigint, 999999999) AS sl_sort
    FROM public.voter_nagar_members vnm
    JOIN public.voters v
      ON v.id = vnm.voter_id
     AND v.tenant_id = p_tenant_id
    WHERE vnm.tenant_id = p_tenant_id
      AND vnm.nagar_key = p_nagar_key
      AND (v_norm_part = 'ALL' OR vnm.part_no = v_norm_part)
      AND (
        v_search = ''
        OR v.applicant_full_name ILIKE '%' || v_search || '%'
        OR v.applicant_full_name_l1 ILIKE '%' || v_search || '%'
        OR v.epic_number ILIKE '%' || v_search || '%'
        OR v.house_number ILIKE '%' || v_search || '%'
        OR v.slnoinpart::text = v_search
      )
  )
  SELECT
    (SELECT pg_catalog.count(*) FROM scoped),
    COALESCE(
      (
        SELECT pg_catalog.jsonb_agg(pg_catalog.to_jsonb(s) - 'sl_sort' ORDER BY s.part_no ASC, s.sl_sort ASC, s.id ASC)
        FROM (
          SELECT *
          FROM scoped
          ORDER BY part_no ASC, sl_sort ASC, id ASC
          OFFSET v_offset
          LIMIT v_limit
        ) s
      ),
      '[]'::jsonb
    )
  INTO v_total, v_items;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'total_count', v_total
  );
END;
$get_nagar_voters$;

REVOKE ALL ON FUNCTION public.get_tenant_nagar_voters(UUID, TEXT, TEXT, TEXT, INTEGER, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_nagar_voters(UUID, TEXT, TEXT, TEXT, INTEGER, INTEGER) TO authenticated;

-- 8. Also update `_extract_voter_group_keys` so Search -> Nagar dropdown matches address-extracted Nagars
CREATE OR REPLACE FUNCTION public._extract_voter_group_keys(p_row public.voters)
RETURNS TABLE (
  group_type    TEXT,
  part_no       TEXT,
  item_key      TEXT,
  item_label    TEXT,
  item_label_en TEXT
)
LANGUAGE SQL
IMMUTABLE
SET search_path = ''
AS $extract_keys$
  WITH base AS (
    SELECT
      COALESCE(NULLIF(pg_catalog.btrim(p_row.part_no), ''), 'Others') AS p_no,
      pg_catalog.btrim(COALESCE(
        NULLIF(pg_catalog.btrim(p_row.applicant_first_name), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name, p_row.applicant_full_name_l1, '')), ' ', 1)
      )) AS fn_mr,
      NULLIF(pg_catalog.btrim(COALESCE(
        NULLIF(pg_catalog.btrim(p_row.applicant_first_name_l1), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name_l1, '')), ' ', 1)
      )), '') AS fn_en,
      pg_catalog.btrim(COALESCE(
        NULLIF(pg_catalog.btrim(p_row.applicant_last_name), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name, p_row.applicant_full_name_l1, '')), ' ',
          GREATEST(pg_catalog.array_length(pg_catalog.string_to_array(pg_catalog.btrim(COALESCE(p_row.applicant_full_name, p_row.applicant_full_name_l1, '')), ' '), 1), 1))
      )) AS ln_mr,
      NULLIF(pg_catalog.btrim(COALESCE(
        NULLIF(pg_catalog.btrim(p_row.applicant_last_name_l1), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name_l1, '')), ' ',
          GREATEST(pg_catalog.array_length(pg_catalog.string_to_array(pg_catalog.btrim(COALESCE(p_row.applicant_full_name_l1, '')), ' '), 1), 1))
      )), '') AS ln_en,
      pg_catalog.btrim(COALESCE(NULLIF(pg_catalog.btrim(p_row.v_address), ''), NULLIF(pg_catalog.btrim(p_row.v_address_l1), ''), '')) AS addr_mr,
      NULLIF(pg_catalog.btrim(COALESCE(p_row.v_address_l1, '')), '') AS addr_en,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.house_number), ''), 'Others') AS hn,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.caste), ''), 'Others') AS v_caste,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.education), ''), 'Others') AS v_edu,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.profession), ''), 'Others') AS v_prof,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.society), ''), 'Others') AS v_soc
  ),
  raw_items AS (
    SELECT 'first_name'::text AS gt, b.fn_mr AS ik, b.fn_mr AS il, b.fn_en AS ile, b.p_no FROM base b WHERE b.fn_mr <> ''
    UNION ALL
    SELECT 'last_name'::text, b.ln_mr, b.ln_mr, b.ln_en, b.p_no FROM base b WHERE b.ln_mr <> ''
    UNION ALL
    SELECT 'address', b.addr_mr, b.addr_mr, b.addr_en, b.p_no FROM base b WHERE b.addr_mr <> ''
    UNION ALL
    SELECT 'house_number', b.hn, b.hn, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'part_no', b.p_no, b.p_no, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'caste', b.v_caste, b.v_caste, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'education', b.v_edu, b.v_edu, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'nagar', r.nagar_key, r.label_mr, r.label_en, b.p_no
    FROM base b
    CROSS JOIN LATERAL public._resolve_voter_nagar_bucket(p_row.nagar, p_row.v_address, p_row.v_address_l1) r
    UNION ALL
    SELECT 'profession', b.v_prof, b.v_prof, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'society', b.v_soc, b.v_soc, NULL::text, b.p_no FROM base b
  )
  SELECT r.gt, 'ALL'::text AS part_no, r.ik, r.il, r.ile FROM raw_items r
  UNION ALL
  SELECT r.gt, r.p_no AS part_no, r.ik, r.il, r.ile FROM raw_items r;
$extract_keys$;

-- 9. Hook Nagar Bucket Rebuild into `_refresh_tenant_summaries_core`
CREATE OR REPLACE FUNCTION public._refresh_tenant_summaries_core(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $refresh_core$
DECLARE
  v_total_voters BIGINT := 0;
  v_voted_count  BIGINT := 0;
  v_spec_count   BIGINT := 0;
  v_dup_groups   BIGINT := 0;
  v_sum_rows     BIGINT := 0;
  v_nagar_cnt    BIGINT := 0;
  v_new_ver      BIGINT := 0;
  v_age_18_25    BIGINT := 0;
  v_age_26_35    BIGINT := 0;
  v_age_36_45    BIGINT := 0;
  v_age_46_59    BIGINT := 0;
  v_age_60_plus  BIGINT := 0;
  v_gender_m     BIGINT := 0;
  v_gender_f     BIGINT := 0;
  v_stats        JSONB;
  v_rec          RECORD;
  v_gid          BIGINT;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  INSERT INTO public._internal_rebuild_locks (tenant_id, backend_pid, locked_at)
  VALUES (p_tenant_id, pg_catalog.pg_backend_pid(), pg_catalog.now())
  ON CONFLICT (tenant_id) DO UPDATE
    SET backend_pid = EXCLUDED.backend_pid,
        locked_at   = EXCLUDED.locked_at;

  DELETE FROM public.voter_duplicate_group_members WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_duplicate_groups WHERE tenant_id = p_tenant_id;

  FOR v_rec IN
    SELECT * FROM public._compute_duplicate_clusters_for_voters(p_tenant_id, NULL)
    ORDER BY voter_count DESC, duplicate_key ASC
  LOOP
    INSERT INTO public.voter_duplicate_groups (
      tenant_id, duplicate_key, display_name_mr, display_name_en,
      display_relation_mr, display_relation_en, gender,
      age_min, age_max, confidence, voter_count
    ) VALUES (
      p_tenant_id, v_rec.duplicate_key, v_rec.display_name_mr, v_rec.display_name_en,
      v_rec.display_relation_mr, v_rec.display_relation_en, v_rec.gender,
      v_rec.age_min, v_rec.age_max, v_rec.confidence, v_rec.voter_count
    )
    RETURNING id INTO v_gid;

    INSERT INTO public.voter_duplicate_group_members (tenant_id, group_id, voter_id)
    SELECT p_tenant_id, v_gid, x
    FROM pg_catalog.unnest(v_rec.member_vids) AS x;

    v_dup_groups := v_dup_groups + 1;
  END LOOP;

  DELETE FROM public.voter_group_summaries WHERE tenant_id = p_tenant_id;

  INSERT INTO public.voter_group_summaries (
    tenant_id, group_type, part_no, item_key, item_label, item_label_en, voter_count
  )
  SELECT
    p_tenant_id,
    k.group_type,
    k.part_no,
    k.item_key,
    pg_catalog.max(k.item_label),
    pg_catalog.max(k.item_label_en COLLATE "C"),
    pg_catalog.count(*)::bigint
  FROM public.voters v
  CROSS JOIN LATERAL public._extract_voter_group_keys(v) k
  WHERE v.tenant_id = p_tenant_id
  GROUP BY k.group_type, k.part_no, k.item_key;
  GET DIAGNOSTICS v_sum_rows = ROW_COUNT;

  v_nagar_cnt := public._rebuild_tenant_nagar_groups(p_tenant_id);

  DELETE FROM public.voter_booth_stats WHERE tenant_id = p_tenant_id;
  INSERT INTO public.voter_booth_stats (tenant_id, part_no, total_voters, voted_count, updated_at)
  SELECT
    p_tenant_id,
    COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others'),
    pg_catalog.count(*)::bigint,
    pg_catalog.count(CASE WHEN v.has_voted IS TRUE OR v.favor_status = 'voted' THEN 1 END)::bigint,
    pg_catalog.now()
  FROM public.voters v
  WHERE v.tenant_id = p_tenant_id
  GROUP BY 2;

  SELECT
    pg_catalog.count(*)::bigint,
    pg_catalog.count(CASE WHEN v.has_voted IS TRUE OR v.favor_status = 'voted' THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.is_special IS TRUE THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.age BETWEEN 18 AND 25 THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.age BETWEEN 26 AND 35 THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.age BETWEEN 36 AND 45 THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.age BETWEEN 46 AND 59 THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.age >= 60 AND v.age <= 120 THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.gender IN ('M', 'Male', 'पुरुष') THEN 1 END)::bigint,
    pg_catalog.count(CASE WHEN v.gender IN ('F', 'Female', 'स्त्री') THEN 1 END)::bigint
  INTO
    v_total_voters, v_voted_count, v_spec_count,
    v_age_18_25, v_age_26_35, v_age_36_45, v_age_46_59, v_age_60_plus,
    v_gender_m, v_gender_f
  FROM public.voters v
  WHERE v.tenant_id = p_tenant_id;

  v_stats := pg_catalog.jsonb_build_object(
    'total_voters', v_total_voters,
    'age_groups', pg_catalog.jsonb_build_object(
      '18-25', v_age_18_25,
      '26-35', v_age_26_35,
      '36-45', v_age_36_45,
      '46-59', v_age_46_59,
      '60+',   v_age_60_plus
    ),
    'gender_groups', pg_catalog.jsonb_build_object(
      'Male',   v_gender_m,
      'Female', v_gender_f
    )
  );

  INSERT INTO public.voter_dashboard_stats (
    tenant_id, stats, total_voters, voted_count, special_count, duplicate_group_count, updated_at
  ) VALUES (
    p_tenant_id, v_stats, v_total_voters, v_voted_count, v_spec_count, v_dup_groups, pg_catalog.now()
  )
  ON CONFLICT (tenant_id) DO UPDATE
    SET stats                 = EXCLUDED.stats,
        total_voters          = EXCLUDED.total_voters,
        voted_count           = EXCLUDED.voted_count,
        special_count         = EXCLUDED.special_count,
        duplicate_group_count = EXCLUDED.duplicate_group_count,
        updated_at            = EXCLUDED.updated_at;

  DELETE FROM public._internal_rebuild_locks WHERE tenant_id = p_tenant_id;
  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  RETURN pg_catalog.jsonb_build_object(
    'status', 'ok',
    'tenant_id', p_tenant_id,
    'total_voters', v_total_voters,
    'summary_rows', v_sum_rows,
    'nagar_buckets', v_nagar_cnt,
    'duplicate_groups', v_dup_groups,
    'summary_version', v_new_ver
  );
END;
$refresh_core$;

REVOKE ALL ON FUNCTION public._refresh_tenant_summaries_core(UUID) FROM PUBLIC, anon, authenticated, service_role;

-- Immediately build Nagar buckets for the active default tenant
SELECT public._rebuild_tenant_nagar_groups('00000000-0000-4000-8000-000000000001'::uuid) AS rebuilt_nagars;

NOTIFY pgrst, 'reload schema';

