-- ============================================================================
-- Voter-Pro Complete Supabase Schema, Indexes, RLS, Triggers, and RPC Setup
-- Target Project: wqmemdlmamqojtmzcoja
-- Idempotent consolidated setup matching the full earlier Supabase structure
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- ----------------------------------------------------------------------------
-- 1. Shared Timestamp Trigger Function
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- ----------------------------------------------------------------------------
-- 2. Tables
-- ----------------------------------------------------------------------------

-- 2a. Voters Table (Excel columns + extended Election Commission & Survey columns)
CREATE TABLE IF NOT EXISTS public.voters (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,

  -- Core Voter List Columns (from Excel)
  slnoinpart INTEGER,                 -- Serial No (numeric for proper 1, 2, ... sorting)
  epic_number TEXT,                   -- EPIC No
  applicant_full_name TEXT,           -- Candidate Name (Marathi)
  applicant_full_name_l1 TEXT,        -- Candidate Name_Eng (English)
  applicant_first_name TEXT,
  applicant_first_name_l1 TEXT,
  applicant_last_name TEXT,
  applicant_last_name_l1 TEXT,
  relation_full_name TEXT,            -- Relation Name (Marathi)
  relation_full_name_l1 TEXT,         -- Relation Name_Eng (English)
  relation_last_name_l1 TEXT,
  relation_type TEXT,                 -- Relation Type (FTHR / HSBN / etc.)
  house_number TEXT,                  -- House No
  age INTEGER,                        -- Age
  gender TEXT,                        -- Gender (M / F / O)
  v_address TEXT,                     -- Address (Marathi)
  v_address_l1 TEXT,                  -- Address Eng (English)
  booth_address TEXT,
  booth_address_l1 TEXT,
  section_no TEXT,
  ac_no TEXT,                         -- AC No
  part_no TEXT,                       -- Part No / Booth No
  new_sr_no TEXT,                     -- New Sr No

  -- Survey & App Management Columns
  mobile_number TEXT,
  party_worker TEXT,
  party_worker_mobile TEXT,
  caste TEXT,
  nagar TEXT,
  society TEXT,
  role TEXT,
  is_dead BOOLEAN DEFAULT FALSE,
  is_special BOOLEAN DEFAULT FALSE,
  birthday DATE,
  education TEXT,
  profession TEXT,
  visited_by TEXT,
  survey_status TEXT DEFAULT 'pending',
  whatsapp_status TEXT,
  favor_status TEXT,
  party TEXT,
  has_voted BOOLEAN DEFAULT FALSE,

  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Ensure any pre-existing partial voters table gets all expected columns
ALTER TABLE public.voters
  ADD COLUMN IF NOT EXISTS applicant_first_name TEXT,
  ADD COLUMN IF NOT EXISTS applicant_first_name_l1 TEXT,
  ADD COLUMN IF NOT EXISTS applicant_last_name TEXT,
  ADD COLUMN IF NOT EXISTS applicant_last_name_l1 TEXT,
  ADD COLUMN IF NOT EXISTS relation_last_name_l1 TEXT,
  ADD COLUMN IF NOT EXISTS v_address_l1 TEXT,
  ADD COLUMN IF NOT EXISTS booth_address TEXT,
  ADD COLUMN IF NOT EXISTS booth_address_l1 TEXT,
  ADD COLUMN IF NOT EXISTS section_no TEXT,
  ADD COLUMN IF NOT EXISTS new_sr_no TEXT,
  ADD COLUMN IF NOT EXISTS mobile_number TEXT,
  ADD COLUMN IF NOT EXISTS party_worker TEXT,
  ADD COLUMN IF NOT EXISTS party_worker_mobile TEXT,
  ADD COLUMN IF NOT EXISTS caste TEXT,
  ADD COLUMN IF NOT EXISTS nagar TEXT,
  ADD COLUMN IF NOT EXISTS society TEXT,
  ADD COLUMN IF NOT EXISTS role TEXT,
  ADD COLUMN IF NOT EXISTS is_dead BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS is_special BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS birthday DATE,
  ADD COLUMN IF NOT EXISTS education TEXT,
  ADD COLUMN IF NOT EXISTS profession TEXT,
  ADD COLUMN IF NOT EXISTS visited_by TEXT,
  ADD COLUMN IF NOT EXISTS survey_status TEXT DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS whatsapp_status TEXT,
  ADD COLUMN IF NOT EXISTS favor_status TEXT,
  ADD COLUMN IF NOT EXISTS party TEXT,
  ADD COLUMN IF NOT EXISTS has_voted BOOLEAN DEFAULT FALSE;

-- Unique constraint on epic_number for idempotent batch upserts
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'voters_epic_number_unique'
  ) THEN
    ALTER TABLE public.voters ADD CONSTRAINT voters_epic_number_unique UNIQUE (epic_number);
  END IF;
END $$;

-- 2b. Admins Table
CREATE TABLE IF NOT EXISTS public.admins (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  mobile_number TEXT NOT NULL,
  email TEXT,
  activation_key TEXT NOT NULL,
  last_login TIMESTAMP WITH TIME ZONE DEFAULT now(),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- 2c. Party Workers Table
CREATE TABLE IF NOT EXISTS public.party_workers (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  mobile TEXT NOT NULL,
  email TEXT,
  address TEXT,
  allocation_area TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- 2d. Queries Table
CREATE TABLE IF NOT EXISTS public.queries (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES public.admins(id) ON DELETE CASCADE,
  user_name TEXT,
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  priority TEXT,
  description TEXT NOT NULL,
  status TEXT DEFAULT 'Under Review',
  response TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 3. Performance Indexes
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_voters_epic_number ON public.voters(epic_number);
CREATE INDEX IF NOT EXISTS idx_voters_part_no ON public.voters(part_no);
CREATE INDEX IF NOT EXISTS idx_voters_part_serial ON public.voters(part_no, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_house_number ON public.voters(house_number);
CREATE INDEX IF NOT EXISTS idx_voters_v_address ON public.voters(v_address);
CREATE INDEX IF NOT EXISTS idx_voters_v_address_l1 ON public.voters(v_address_l1);
CREATE INDEX IF NOT EXISTS idx_voters_is_special ON public.voters(is_special);
CREATE INDEX IF NOT EXISTS idx_voters_party ON public.voters(party);
CREATE INDEX IF NOT EXISTS idx_voters_caste ON public.voters(caste);
CREATE INDEX IF NOT EXISTS idx_voters_mobile_number ON public.voters(mobile_number);
CREATE INDEX IF NOT EXISTS idx_voters_names_composite ON public.voters(applicant_full_name, relation_full_name);
CREATE INDEX IF NOT EXISTS idx_voters_fullname_norm ON public.voters (LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')));
CREATE INDEX IF NOT EXISTS idx_voters_slnoinpart ON public.voters(slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_age_slno ON public.voters(age, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_gender_age ON public.voters(gender, age, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_fullname_trgm ON public.voters USING GIN (applicant_full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_fullname_l1_trgm ON public.voters USING GIN (applicant_full_name_l1 gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_epic_trgm ON public.voters USING GIN (epic_number gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_trgm ON public.voters USING GIN (v_address gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_l1_trgm ON public.voters USING GIN (v_address_l1 gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_admins_mobile_number ON public.admins(mobile_number);

CREATE INDEX IF NOT EXISTS idx_queries_user_id ON public.queries(user_id);
CREATE INDEX IF NOT EXISTS idx_queries_category ON public.queries(category);
CREATE INDEX IF NOT EXISTS idx_queries_priority ON public.queries(priority);
CREATE INDEX IF NOT EXISTS idx_queries_status ON public.queries(status);
CREATE INDEX IF NOT EXISTS idx_queries_created_at ON public.queries(created_at DESC);

-- ----------------------------------------------------------------------------
-- 4. Update Triggers
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS update_voters_updated_at ON public.voters;
CREATE TRIGGER update_voters_updated_at
  BEFORE UPDATE ON public.voters
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_admins_updated_at ON public.admins;
CREATE TRIGGER update_admins_updated_at
  BEFORE UPDATE ON public.admins
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_party_workers_updated_at ON public.party_workers;
CREATE TRIGGER update_party_workers_updated_at
  BEFORE UPDATE ON public.party_workers
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_queries_updated_at ON public.queries;
CREATE TRIGGER trigger_update_queries_updated_at
  BEFORE UPDATE ON public.queries
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- ----------------------------------------------------------------------------
-- 5. Row Level Security & Access Grants
-- ----------------------------------------------------------------------------
ALTER TABLE public.voters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.party_workers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.queries ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all operations on voters" ON public.voters;
CREATE POLICY "Allow all operations on voters"
  ON public.voters FOR ALL
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all operations on admins" ON public.admins;
DROP POLICY IF EXISTS "Authenticated users can read admins" ON public.admins;
DROP POLICY IF EXISTS "Authenticated users can insert admins" ON public.admins;
DROP POLICY IF EXISTS "Authenticated users can update admins" ON public.admins;
CREATE POLICY "Allow all operations on admins"
  ON public.admins FOR ALL
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all operations on party_workers" ON public.party_workers;
DROP POLICY IF EXISTS "Authenticated users can manage party workers" ON public.party_workers;
CREATE POLICY "Allow all operations on party_workers"
  ON public.party_workers FOR ALL
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all operations on queries" ON public.queries;
DROP POLICY IF EXISTS queries_select_own ON public.queries;
DROP POLICY IF EXISTS queries_insert_own ON public.queries;
DROP POLICY IF EXISTS queries_update_own ON public.queries;
DROP POLICY IF EXISTS queries_delete_own ON public.queries;
CREATE POLICY "Allow all operations on queries"
  ON public.queries FOR ALL
  USING (true) WITH CHECK (true);

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON TABLE public.voters, public.admins, public.party_workers, public.queries TO anon, authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 6. RPC Functions
-- ----------------------------------------------------------------------------

-- 6a. Overall statistics (Total, Age Groups, Gender Groups)
CREATE OR REPLACE FUNCTION public.get_voter_statistics()
RETURNS JSON
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  total_count INTEGER;
  age_18_24 INTEGER;
  age_25_39 INTEGER;
  age_40_59 INTEGER;
  age_60_plus INTEGER;
  gender_male INTEGER;
  gender_female INTEGER;
BEGIN
  SELECT COUNT(*) INTO total_count FROM public.voters;
  SELECT COUNT(*) INTO age_18_24 FROM public.voters WHERE age >= 18 AND age <= 24;
  SELECT COUNT(*) INTO age_25_39 FROM public.voters WHERE age >= 25 AND age <= 39;
  SELECT COUNT(*) INTO age_40_59 FROM public.voters WHERE age >= 40 AND age <= 59;
  SELECT COUNT(*) INTO age_60_plus FROM public.voters WHERE age >= 60;
  SELECT COUNT(*) INTO gender_male FROM public.voters WHERE gender IN ('M', 'Male');
  SELECT COUNT(*) INTO gender_female FROM public.voters WHERE gender IN ('F', 'Female');

  RETURN json_build_object(
    'total_voters', COALESCE(total_count, 0),
    'age_groups', json_build_object(
      '18-24', COALESCE(age_18_24, 0),
      '25-39', COALESCE(age_25_39, 0),
      '40-59', COALESCE(age_40_59, 0),
      '60+', COALESCE(age_60_plus, 0)
    ),
    'gender_groups', json_build_object(
      'Male', COALESCE(gender_male, 0),
      'Female', COALESCE(gender_female, 0)
    )
  );
END;
$$;

-- 6b. Distinct part numbers sorted numerically
DROP FUNCTION IF EXISTS public.get_distinct_part_numbers();
CREATE OR REPLACE FUNCTION public.get_distinct_part_numbers()
RETURNS TABLE (part_no TEXT)
LANGUAGE SQL
STABLE
AS $$
  SELECT v.part_no
  FROM public.voters v
  WHERE v.part_no IS NOT NULL AND TRIM(v.part_no) != ''
  GROUP BY v.part_no
  ORDER BY NULLIF(REGEXP_REPLACE(v.part_no, '\D', '', 'g'), '')::INTEGER NULLS LAST, v.part_no;
$$;

-- 6c. Part/Booth wise voter counts
DROP FUNCTION IF EXISTS public.get_part_no_counts();
CREATE OR REPLACE FUNCTION public.get_part_no_counts()
RETURNS TABLE (
  part_no TEXT,
  count BIGINT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT part_no, count, voter_count
  FROM (
    SELECT
      COALESCE(NULLIF(TRIM(v.part_no), ''), 'Others') AS part_no,
      COUNT(*) AS count,
      COUNT(*) AS voter_count
    FROM public.voters v
    GROUP BY COALESCE(NULLIF(TRIM(v.part_no), ''), 'Others')
  ) t
  ORDER BY NULLIF(REGEXP_REPLACE(part_no, '\D', '', 'g'), '')::INTEGER NULLS LAST, part_no;
$$;

-- 6d. Address wise counts
DROP FUNCTION IF EXISTS public.get_address_counts();
CREATE OR REPLACE FUNCTION public.get_address_counts()
RETURNS TABLE (
  address TEXT,
  address_en TEXT,
  address_mr TEXT,
  part_no TEXT,
  voter_count BIGINT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(v_address, v_address_l1, '') AS address,
    COALESCE(v_address_l1, '') AS address_en,
    COALESCE(v_address, '') AS address_mr,
    part_no,
    COUNT(*) AS voter_count,
    COUNT(*) AS count
  FROM public.voters
  WHERE COALESCE(v_address, v_address_l1, '') != ''
  GROUP BY
    COALESCE(v_address, v_address_l1, ''),
    COALESCE(v_address_l1, ''),
    COALESCE(v_address, ''),
    part_no
  ORDER BY voter_count DESC, address;
$$;

-- 6e. Caste counts
DROP FUNCTION IF EXISTS public.get_caste_counts();
CREATE OR REPLACE FUNCTION public.get_caste_counts()
RETURNS TABLE (
  caste TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(caste), ''), 'Others') AS caste,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(caste), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_caste_with_counts();
CREATE OR REPLACE FUNCTION public.get_caste_with_counts()
RETURNS TABLE (
  caste_name TEXT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(caste), ''), 'Others') AS caste_name,
    COUNT(*) AS count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(caste), ''), 'Others')
  ORDER BY count DESC;
$$;

-- 6f. Education counts
DROP FUNCTION IF EXISTS public.get_education_counts();
CREATE OR REPLACE FUNCTION public.get_education_counts()
RETURNS TABLE (
  education TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(education), ''), 'Others') AS education,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(education), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

-- 6g. Family counts
DROP FUNCTION IF EXISTS public.get_family_counts();
CREATE OR REPLACE FUNCTION public.get_family_counts()
RETURNS TABLE (
  house_number TEXT,
  part_no TEXT,
  voter_count BIGINT,
  sample_address TEXT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(house_number), ''), 'Unknown') AS house_number,
    part_no,
    COUNT(*) AS voter_count,
    MAX(COALESCE(v_address, v_address_l1, '')) AS sample_address
  FROM public.voters
  WHERE COALESCE(NULLIF(TRIM(house_number), ''), '') != ''
  GROUP BY COALESCE(NULLIF(TRIM(house_number), ''), 'Unknown'), part_no
  ORDER BY voter_count DESC, house_number;
$$;

-- 6h. Favour / Party counts
DROP FUNCTION IF EXISTS public.get_favour_counts();
CREATE OR REPLACE FUNCTION public.get_favour_counts()
RETURNS TABLE (
  favour_status TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(party), ''), 'Others') AS favour_status,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(party), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

-- 6i. House number counts (overall + by part_no)
DROP FUNCTION IF EXISTS public.get_house_number_counts();
CREATE OR REPLACE FUNCTION public.get_house_number_counts()
RETURNS TABLE (
  house_number TEXT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT * FROM (
    SELECT
      CASE
        WHEN house_number IS NULL OR TRIM(house_number) = '' THEN 'Others'
        ELSE TRIM(house_number)
      END AS house_number,
      COUNT(*) AS count
    FROM public.voters
    GROUP BY 1
  ) t
  ORDER BY
    CASE WHEN house_number = 'Others' THEN 1 ELSE 0 END,
    count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_house_number_counts_by_ac(TEXT);
CREATE OR REPLACE FUNCTION public.get_house_number_counts_by_ac(p_part_no TEXT DEFAULT NULL)
RETURNS TABLE (
  house_number TEXT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT * FROM (
    SELECT
      CASE
        WHEN house_number IS NULL OR TRIM(house_number) = '' THEN 'Others'
        ELSE TRIM(house_number)
      END AS house_number,
      COUNT(*) AS count
    FROM public.voters
    WHERE
      CASE
        WHEN p_part_no IS NULL THEN TRUE
        ELSE part_no = p_part_no
      END
    GROUP BY 1
  ) t
  ORDER BY
    CASE WHEN house_number = 'Others' THEN 1 ELSE 0 END,
    count DESC;
$$;

-- 6j. Last name and first name counts
DROP FUNCTION IF EXISTS public.get_lastname_counts();
CREATE OR REPLACE FUNCTION public.get_lastname_counts()
RETURNS TABLE (
  last_name TEXT,
  last_name_en TEXT,
  last_name_mr TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  WITH name_data AS (
    SELECT
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, applicant_full_name_l1, ''), ' ',
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name, applicant_full_name_l1, '')), ' '), 1),
          1
        )
      )) AS last_name,
      TRIM(SPLIT_PART(COALESCE(applicant_full_name_l1, ''), ' ',
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name_l1, '')), ' '), 1),
          1
        )
      )) AS last_name_en,
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, ''), ' ',
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(COALESCE(applicant_full_name, '')), ' '), 1),
          1
        )
      )) AS last_name_mr,
      part_no
    FROM public.voters
    WHERE COALESCE(applicant_full_name, applicant_full_name_l1, '') != ''
  )
  SELECT
    LOWER(last_name) AS last_name,
    last_name_en,
    last_name_mr,
    part_no,
    COUNT(*) AS voter_count
  FROM name_data
  WHERE last_name != ''
  GROUP BY LOWER(last_name), last_name_en, last_name_mr, part_no
  ORDER BY voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_last_names_with_counts();
CREATE OR REPLACE FUNCTION public.get_last_names_with_counts()
RETURNS TABLE (
  last_name TEXT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  WITH extracted_names AS (
    SELECT
      COALESCE(
        NULLIF(TRIM(SPLIT_PART(applicant_full_name, ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(applicant_full_name), ' '), 1), 1)
        )), ''),
        NULLIF(TRIM(SPLIT_PART(applicant_full_name_l1, ' ',
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(TRIM(applicant_full_name_l1), ' '), 1), 1)
        )), '')
      ) AS extracted_last_name
    FROM public.voters
  )
  SELECT
    extracted_last_name AS last_name,
    COUNT(*) AS count
  FROM extracted_names
  WHERE extracted_last_name IS NOT NULL AND extracted_last_name != ''
  GROUP BY extracted_last_name
  ORDER BY count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_first_names_with_counts();
CREATE OR REPLACE FUNCTION public.get_first_names_with_counts()
RETURNS TABLE (
  first_name TEXT,
  count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  WITH extracted_names AS (
    SELECT
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, applicant_full_name_l1, ''), ' ', 1)) AS extracted_first_name
    FROM public.voters
  )
  SELECT
    extracted_first_name AS first_name,
    COUNT(*) AS count
  FROM extracted_names
  WHERE extracted_first_name IS NOT NULL AND extracted_first_name != ''
  GROUP BY extracted_first_name
  ORDER BY count DESC;
$$;

-- 6k. Nagar, Profession, and Society counts
DROP FUNCTION IF EXISTS public.get_nagar_counts();
CREATE OR REPLACE FUNCTION public.get_nagar_counts()
RETURNS TABLE (
  nagar TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(nagar), ''), 'Others') AS nagar,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(nagar), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_profession_counts();
CREATE OR REPLACE FUNCTION public.get_profession_counts()
RETURNS TABLE (
  profession TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(profession), ''), 'Others') AS profession,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(profession), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

DROP FUNCTION IF EXISTS public.get_society_counts();
CREATE OR REPLACE FUNCTION public.get_society_counts()
RETURNS TABLE (
  society TEXT,
  part_no TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
AS $$
  SELECT
    COALESCE(NULLIF(TRIM(society), ''), 'Others') AS society,
    part_no,
    COUNT(*) AS voter_count
  FROM public.voters
  GROUP BY COALESCE(NULLIF(TRIM(society), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;

-- 6l. Duplicate voters matched by complete full name (optimized normalized full-name join)
CREATE OR REPLACE FUNCTION public.get_duplicate_voters()
RETURNS SETOF public.voters
LANGUAGE SQL
SECURITY DEFINER
STABLE
AS $$
  SELECT v.*
  FROM public.voters v
  INNER JOIN (
    SELECT LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')) AS norm_name
    FROM public.voters
    WHERE applicant_full_name IS NOT NULL AND TRIM(applicant_full_name) != ''
    GROUP BY LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g'))
    HAVING COUNT(*) > 1
  ) dup ON LOWER(REGEXP_REPLACE(TRIM(v.applicant_full_name), '\s+', ' ', 'g')) = dup.norm_name
  ORDER BY LOWER(REGEXP_REPLACE(TRIM(v.applicant_full_name), '\s+', ' ', 'g')), v.part_no, v.slnoinpart;
$$;

-- 6m. Vote completion stats
CREATE OR REPLACE FUNCTION public.get_vote_completion_stats()
RETURNS JSON
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  family_total INT;
  family_completed INT;
  duplicate_total INT;
  duplicate_completed INT;
  special_total INT;
  special_completed INT;
  worker_total INT;
  worker_completed INT;
BEGIN
  WITH normalized_voters AS (
    SELECT
      part_no,
      (regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'))[
        array_length(regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'), 1)
      ] AS last_name,
      favor_status,
      REGEXP_REPLACE(TRANSLATE(house_number, '०१२३४५६७८९', '0123456789'), '\D', '', 'g') AS norm_house_no
    FROM public.voters
  ),
  family_groups AS (
    SELECT
      COUNT(*) AS member_count,
      COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) AS voted_count
    FROM normalized_voters
    WHERE norm_house_no IS NOT NULL AND norm_house_no != ''
    GROUP BY part_no, norm_house_no, last_name
    HAVING COUNT(*) > 1
  )
  SELECT
    COALESCE(SUM(member_count), 0),
    COALESCE(SUM(voted_count), 0)
  INTO family_total, family_completed
  FROM family_groups;

  SELECT
    COUNT(*),
    COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
  INTO special_total, special_completed
  FROM public.voters
  WHERE is_special = true;

  SELECT
    COUNT(*),
    COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
  INTO worker_total, worker_completed
  FROM public.voters
  WHERE party_worker IS NOT NULL AND party_worker != '';

  WITH dup_groups AS (
    SELECT
      LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')) AS norm_name,
      COUNT(*) AS cnt,
      COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) AS voted_cnt
    FROM public.voters
    WHERE applicant_full_name IS NOT NULL AND TRIM(applicant_full_name) != ''
    GROUP BY LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g'))
    HAVING COUNT(*) > 1
  )
  SELECT
    COALESCE(SUM(cnt), 0),
    COALESCE(SUM(voted_cnt), 0)
  INTO duplicate_total, duplicate_completed
  FROM dup_groups;

  RETURN json_build_object(
    'family', json_build_object('total', COALESCE(family_total, 0), 'completed', COALESCE(family_completed, 0)),
    'duplicate', json_build_object('total', COALESCE(duplicate_total, 0), 'completed', COALESCE(duplicate_completed, 0)),
    'special', json_build_object('total', COALESCE(special_total, 0), 'completed', COALESCE(special_completed, 0)),
    'party_worker', json_build_object('total', COALESCE(worker_total, 0), 'completed', COALESCE(worker_completed, 0))
  );
END;
$$;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

-- Refresh PostgREST schema cache
NOTIFY pgrst, 'reload schema';
