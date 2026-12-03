-- ============================================================================
-- Precomputed Voter Group Summaries & Dashboard Stats
-- Eliminates slow live GROUP BY / SPLIT_PART scans across 64k+ voters on
-- Last Name Wise, House Number Wise, Address Wise, Booth Wise, Caste Wise,
-- Education Wise, Nagar Wise, Profession Wise, and Society Wise screens.
--
-- Run this once in the Supabase SQL Editor for project wqmemdlmamqojtmzcoja.
-- Whenever voter data is bulk-updated, run:
--   SELECT public.refresh_voter_group_summaries();
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- ----------------------------------------------------------------------------
-- 1. Precomputed Group Summaries Table
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_group_summaries (
  id BIGSERIAL PRIMARY KEY,
  group_type TEXT NOT NULL,           -- last_name | house_number | address | part_no | caste | education | nagar | profession | society
  part_no TEXT NOT NULL DEFAULT 'ALL',-- 'ALL' for overall totals, or specific booth/part_no
  item_key TEXT NOT NULL,             -- Exact value used when filtering voters table
  item_label TEXT NOT NULL,           -- Primary/Marathi label for display
  item_label_en TEXT,                 -- Optional English label (used for last_name & address)
  voter_count BIGINT NOT NULL DEFAULT 0,
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  CONSTRAINT voter_group_summaries_unique UNIQUE (group_type, part_no, item_key)
);

ALTER TABLE public.voter_group_summaries ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all voter_group_summaries" ON public.voter_group_summaries;
CREATE POLICY "Allow all voter_group_summaries"
  ON public.voter_group_summaries FOR ALL
  USING (true)
  WITH CHECK (true);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.voter_group_summaries TO anon, authenticated, service_role;
GRANT USAGE, SELECT ON SEQUENCE public.voter_group_summaries_id_seq TO anon, authenticated, service_role;

-- Fast composite index for 50-row paged reads sorted by voter_count DESC
CREATE INDEX IF NOT EXISTS idx_group_summaries_lookup
  ON public.voter_group_summaries (group_type, part_no, voter_count DESC, id ASC);

-- Fast trigram indexes for instant bilingual category search
CREATE INDEX IF NOT EXISTS idx_group_summaries_label_trgm
  ON public.voter_group_summaries USING gin (item_label gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_group_summaries_label_en_trgm
  ON public.voter_group_summaries USING gin (item_label_en gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_group_summaries_key_trgm
  ON public.voter_group_summaries USING gin (item_key gin_trgm_ops);

-- Fast exact-match B-tree indexes on voters for drill-down clicks
CREATE INDEX IF NOT EXISTS idx_voters_last_name ON public.voters (applicant_last_name, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_house_number ON public.voters (house_number, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_v_address ON public.voters (v_address, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_caste ON public.voters (caste, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_education ON public.voters (education, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_nagar ON public.voters (nagar, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_profession ON public.voters (profession, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_society ON public.voters (society, slnoinpart);

-- ----------------------------------------------------------------------------
-- 2. Single-Row Precomputed Dashboard Stats Table
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_dashboard_stats (
  id INTEGER PRIMARY KEY DEFAULT 1,
  stats JSONB NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

ALTER TABLE public.voter_dashboard_stats ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all voter_dashboard_stats" ON public.voter_dashboard_stats;
CREATE POLICY "Allow all voter_dashboard_stats"
  ON public.voter_dashboard_stats FOR ALL
  USING (true)
  WITH CHECK (true);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.voter_dashboard_stats TO anon, authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 3. Refresh Function: computes and stores all unique categories + counts
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.refresh_voter_group_summaries()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total_rows BIGINT;
  v_total_voters BIGINT;
  age_18_25 BIGINT;
  age_26_35 BIGINT;
  age_36_45 BIGINT;
  age_46_60 BIGINT;
  age_60_plus BIGINT;
  gender_male BIGINT;
  gender_female BIGINT;
  v_stats JSONB;
BEGIN
  TRUNCATE TABLE public.voter_group_summaries RESTART IDENTITY;

  -- A) last_name: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'last_name',
    'ALL',
    ln_mr,
    ln_mr,
    MAX(NULLIF(ln_en, '')),
    COUNT(*)
  FROM (
    SELECT
      TRIM(COALESCE(
        NULLIF(TRIM(applicant_last_name), ''),
        SPLIT_PART(TRIM(COALESCE(applicant_full_name, applicant_full_name_l1, '')), ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name, applicant_full_name_l1, '')), ' '), 1), 1))
      )) AS ln_mr,
      TRIM(COALESCE(
        NULLIF(TRIM(applicant_last_name_l1), ''),
        SPLIT_PART(TRIM(COALESCE(applicant_full_name_l1, '')), ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name_l1, '')), ' '), 1), 1))
      )) AS ln_en
    FROM public.voters
    WHERE COALESCE(applicant_last_name, applicant_full_name, applicant_full_name_l1, '') != ''
  ) s
  WHERE ln_mr != ''
  GROUP BY ln_mr;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'last_name',
    p_no,
    ln_mr,
    ln_mr,
    MAX(NULLIF(ln_en, '')),
    COUNT(*)
  FROM (
    SELECT
      COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
      TRIM(COALESCE(
        NULLIF(TRIM(applicant_last_name), ''),
        SPLIT_PART(TRIM(COALESCE(applicant_full_name, applicant_full_name_l1, '')), ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name, applicant_full_name_l1, '')), ' '), 1), 1))
      )) AS ln_mr,
      TRIM(COALESCE(
        NULLIF(TRIM(applicant_last_name_l1), ''),
        SPLIT_PART(TRIM(COALESCE(applicant_full_name_l1, '')), ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name_l1, '')), ' '), 1), 1))
      )) AS ln_en
    FROM public.voters
    WHERE COALESCE(applicant_last_name, applicant_full_name, applicant_full_name_l1, '') != ''
  ) s
  WHERE ln_mr != ''
  GROUP BY p_no, ln_mr;

  -- B) house_number: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'house_number',
    'ALL',
    hn,
    hn,
    NULL,
    COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(house_number), ''), 'Others') AS hn
    FROM public.voters
  ) s
  GROUP BY hn;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'house_number',
    p_no,
    hn,
    hn,
    NULL,
    COUNT(*)
  FROM (
    SELECT
      COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
      COALESCE(NULLIF(TRIM(house_number), ''), 'Others') AS hn
    FROM public.voters
  ) s
  GROUP BY p_no, hn;

  -- C) address: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'address',
    'ALL',
    addr_mr,
    addr_mr,
    MAX(NULLIF(addr_en, '')),
    COUNT(*)
  FROM (
    SELECT
      TRIM(COALESCE(NULLIF(TRIM(v_address), ''), NULLIF(TRIM(v_address_l1), ''), '')) AS addr_mr,
      TRIM(COALESCE(v_address_l1, '')) AS addr_en
    FROM public.voters
  ) s
  WHERE addr_mr != ''
  GROUP BY addr_mr;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'address',
    p_no,
    addr_mr,
    addr_mr,
    MAX(NULLIF(addr_en, '')),
    COUNT(*)
  FROM (
    SELECT
      COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
      TRIM(COALESCE(NULLIF(TRIM(v_address), ''), NULLIF(TRIM(v_address_l1), ''), '')) AS addr_mr,
      TRIM(COALESCE(v_address_l1, '')) AS addr_en
    FROM public.voters
  ) s
  WHERE addr_mr != ''
  GROUP BY p_no, addr_mr;

  -- D) part_no (Booth Wise): ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'part_no',
    'ALL',
    p_no,
    p_no,
    NULL,
    COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no
    FROM public.voters
  ) s
  GROUP BY p_no;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT
    'part_no',
    p_no,
    p_no,
    p_no,
    NULL,
    COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no
    FROM public.voters
  ) s
  GROUP BY p_no;

  -- E) caste: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'caste', 'ALL', val, val, NULL, COUNT(*)
  FROM (SELECT COALESCE(NULLIF(TRIM(caste), ''), 'Others') AS val FROM public.voters) s
  GROUP BY val;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'caste', p_no, val, val, NULL, COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
           COALESCE(NULLIF(TRIM(caste), ''), 'Others') AS val
    FROM public.voters
  ) s
  GROUP BY p_no, val;

  -- F) education: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'education', 'ALL', val, val, NULL, COUNT(*)
  FROM (SELECT COALESCE(NULLIF(TRIM(education), ''), 'Others') AS val FROM public.voters) s
  GROUP BY val;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'education', p_no, val, val, NULL, COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
           COALESCE(NULLIF(TRIM(education), ''), 'Others') AS val
    FROM public.voters
  ) s
  GROUP BY p_no, val;

  -- G) nagar: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'nagar', 'ALL', val, val, NULL, COUNT(*)
  FROM (SELECT COALESCE(NULLIF(TRIM(nagar), ''), 'Others') AS val FROM public.voters) s
  GROUP BY val;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'nagar', p_no, val, val, NULL, COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
           COALESCE(NULLIF(TRIM(nagar), ''), 'Others') AS val
    FROM public.voters
  ) s
  GROUP BY p_no, val;

  -- H) profession: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'profession', 'ALL', val, val, NULL, COUNT(*)
  FROM (SELECT COALESCE(NULLIF(TRIM(profession), ''), 'Others') AS val FROM public.voters) s
  GROUP BY val;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'profession', p_no, val, val, NULL, COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
           COALESCE(NULLIF(TRIM(profession), ''), 'Others') AS val
    FROM public.voters
  ) s
  GROUP BY p_no, val;

  -- I) society: ALL + per part_no
  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'society', 'ALL', val, val, NULL, COUNT(*)
  FROM (SELECT COALESCE(NULLIF(TRIM(society), ''), 'Others') AS val FROM public.voters) s
  GROUP BY val;

  INSERT INTO public.voter_group_summaries (group_type, part_no, item_key, item_label, item_label_en, voter_count)
  SELECT 'society', p_no, val, val, NULL, COUNT(*)
  FROM (
    SELECT COALESCE(NULLIF(TRIM(part_no), ''), 'Others') AS p_no,
           COALESCE(NULLIF(TRIM(society), ''), 'Others') AS val
    FROM public.voters
  ) s
  GROUP BY p_no, val;

  -- J) Precompute Dashboard Stats
  SELECT
    COUNT(*),
    COUNT(CASE WHEN age >= 18 AND age <= 25 THEN 1 END),
    COUNT(CASE WHEN age >= 26 AND age <= 35 THEN 1 END),
    COUNT(CASE WHEN age >= 36 AND age <= 45 THEN 1 END),
    COUNT(CASE WHEN age >= 46 AND age <= 60 THEN 1 END),
    COUNT(CASE WHEN age > 60 THEN 1 END),
    COUNT(CASE WHEN gender IN ('M', 'Male', 'पुरुष') THEN 1 END),
    COUNT(CASE WHEN gender IN ('F', 'Female', 'स्त्री') THEN 1 END)
  INTO
    v_total_voters, age_18_25, age_26_35, age_36_45, age_46_60, age_60_plus, gender_male, gender_female
  FROM public.voters;

  v_stats := jsonb_build_object(
    'total_voters', COALESCE(v_total_voters, 0),
    'age_groups', jsonb_build_object(
      '18-25', COALESCE(age_18_25, 0),
      '26-35', COALESCE(age_26_35, 0),
      '36-45', COALESCE(age_36_45, 0),
      '46-60', COALESCE(age_46_60, 0),
      '60+', COALESCE(age_60_plus, 0)
    ),
    'gender_groups', jsonb_build_object(
      'Male', COALESCE(gender_male, 0),
      'Female', COALESCE(gender_female, 0)
    )
  );

  INSERT INTO public.voter_dashboard_stats (id, stats, updated_at)
  VALUES (1, v_stats, now())
  ON CONFLICT (id) DO UPDATE
    SET stats = EXCLUDED.stats,
        updated_at = EXCLUDED.updated_at;

  SELECT COUNT(*) INTO v_total_rows FROM public.voter_group_summaries;
  RETURN json_build_object(
    'status', 'ok',
    'total_voters', COALESCE(v_total_voters, 0),
    'summary_rows', COALESCE(v_total_rows, 0)
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 4. Update existing RPCs to read instantaneously from precomputed tables
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_voter_statistics()
RETURNS JSON
LANGUAGE SQL
STABLE
AS $$
  SELECT COALESCE(
    (SELECT stats::json FROM public.voter_dashboard_stats WHERE id = 1),
    json_build_object('total_voters', 0)
  );
$$;

DROP FUNCTION IF EXISTS public.get_distinct_part_numbers();
CREATE OR REPLACE FUNCTION public.get_distinct_part_numbers()
RETURNS TABLE (part_no TEXT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS part_no
  FROM public.voter_group_summaries
  WHERE group_type = 'part_no' AND part_no = 'ALL' AND item_key != 'Others'
  ORDER BY NULLIF(REGEXP_REPLACE(item_key, '\D', '', 'g'), '')::INTEGER NULLS LAST, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_part_no_counts();
CREATE OR REPLACE FUNCTION public.get_part_no_counts()
RETURNS TABLE (part_no TEXT, count BIGINT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS part_no, voter_count AS count, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'part_no' AND part_no = 'ALL'
  ORDER BY NULLIF(REGEXP_REPLACE(item_key, '\D', '', 'g'), '')::INTEGER NULLS LAST, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_address_counts();
CREATE OR REPLACE FUNCTION public.get_address_counts()
RETURNS TABLE (address TEXT, address_en TEXT, address_mr TEXT, part_no TEXT, voter_count BIGINT, count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    item_label AS address,
    COALESCE(item_label_en, '') AS address_en,
    item_label AS address_mr,
    part_no,
    voter_count,
    voter_count AS count
  FROM public.voter_group_summaries
  WHERE group_type = 'address' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_house_number_counts();
CREATE OR REPLACE FUNCTION public.get_house_number_counts()
RETURNS TABLE (house_number TEXT, count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS house_number, voter_count AS count
  FROM public.voter_group_summaries
  WHERE group_type = 'house_number' AND part_no = 'ALL'
  ORDER BY CASE WHEN item_key = 'Others' THEN 1 ELSE 0 END, voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_house_number_counts_by_ac(TEXT);
CREATE OR REPLACE FUNCTION public.get_house_number_counts_by_ac(p_part_no TEXT DEFAULT NULL)
RETURNS TABLE (house_number TEXT, count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS house_number, voter_count AS count
  FROM public.voter_group_summaries
  WHERE group_type = 'house_number' AND part_no = COALESCE(NULLIF(TRIM(p_part_no), ''), 'ALL')
  ORDER BY CASE WHEN item_key = 'Others' THEN 1 ELSE 0 END, voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_lastname_counts();
CREATE OR REPLACE FUNCTION public.get_lastname_counts()
RETURNS TABLE (last_name TEXT, last_name_en TEXT, last_name_mr TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    LOWER(item_key) AS last_name,
    COALESCE(item_label_en, '') AS last_name_en,
    item_label AS last_name_mr,
    part_no,
    voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'last_name' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_last_names_with_counts();
CREATE OR REPLACE FUNCTION public.get_last_names_with_counts()
RETURNS TABLE (last_name TEXT, count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_label AS last_name, voter_count AS count
  FROM public.voter_group_summaries
  WHERE group_type = 'last_name' AND part_no = 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_caste_counts();
CREATE OR REPLACE FUNCTION public.get_caste_counts()
RETURNS TABLE (caste TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS caste, part_no, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'caste' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_education_counts();
CREATE OR REPLACE FUNCTION public.get_education_counts()
RETURNS TABLE (education TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS education, part_no, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'education' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_nagar_counts();
CREATE OR REPLACE FUNCTION public.get_nagar_counts()
RETURNS TABLE (nagar TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS nagar, part_no, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'nagar' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_profession_counts();
CREATE OR REPLACE FUNCTION public.get_profession_counts()
RETURNS TABLE (profession TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS profession, part_no, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'profession' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

DROP FUNCTION IF EXISTS public.get_society_counts();
CREATE OR REPLACE FUNCTION public.get_society_counts()
RETURNS TABLE (society TEXT, part_no TEXT, voter_count BIGINT)
LANGUAGE SQL
STABLE
AS $$
  SELECT item_key AS society, part_no, voter_count
  FROM public.voter_group_summaries
  WHERE group_type = 'society' AND part_no != 'ALL'
  ORDER BY voter_count DESC, item_key;
$$;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

-- Populate precomputed summaries immediately!
SELECT public.refresh_voter_group_summaries();

-- Refresh PostgREST schema cache so the new tables & functions are immediately visible
NOTIFY pgrst, 'reload schema';
