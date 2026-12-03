-- ============================================================================
-- M2 + M3: Non-Destructive Backfill, Constraints, Normalization, Summaries,
--          Duplicate Clusters & Dashboard Stats Swap (Preserves all 64,284 UUIDs)
-- Prerequisite: Run 20261203_01_mt_control_plane.sql (M1) first.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- M2.2: Add nullable tenant_id BEFORE attaching compatibility triggers
-- ----------------------------------------------------------------------------
ALTER TABLE public.voters ADD COLUMN IF NOT EXISTS tenant_id UUID;
ALTER TABLE public.voter_group_summaries ADD COLUMN IF NOT EXISTS tenant_id UUID;
ALTER TABLE public.party_workers ADD COLUMN IF NOT EXISTS tenant_id UUID;
ALTER TABLE public.queries ADD COLUMN IF NOT EXISTS tenant_id UUID;

-- ----------------------------------------------------------------------------
-- M2.3: Temporary compatibility trigger (assigns Default Tenant if NULL during M2-M4)
--       Dropped cleanly in M5 security cutover.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_temp_assign_default_tenant()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := '00000000-0000-4000-8000-000000000001'::uuid;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_temp_voters_tenant ON public.voters;
CREATE TRIGGER trg_temp_voters_tenant
  BEFORE INSERT OR UPDATE ON public.voters
  FOR EACH ROW EXECUTE FUNCTION public.trg_temp_assign_default_tenant();

DROP TRIGGER IF EXISTS trg_temp_summaries_tenant ON public.voter_group_summaries;
CREATE TRIGGER trg_temp_summaries_tenant
  BEFORE INSERT OR UPDATE ON public.voter_group_summaries
  FOR EACH ROW EXECUTE FUNCTION public.trg_temp_assign_default_tenant();

DROP TRIGGER IF EXISTS trg_temp_workers_tenant ON public.party_workers;
CREATE TRIGGER trg_temp_workers_tenant
  BEFORE INSERT OR UPDATE ON public.party_workers
  FOR EACH ROW EXECUTE FUNCTION public.trg_temp_assign_default_tenant();

DROP TRIGGER IF EXISTS trg_temp_queries_tenant ON public.queries;
CREATE TRIGGER trg_temp_queries_tenant
  BEFORE INSERT OR UPDATE ON public.queries
  FOR EACH ROW EXECUTE FUNCTION public.trg_temp_assign_default_tenant();

-- ----------------------------------------------------------------------------
-- M2.4: Rollback-safe smoke test for trg_temp_assign_default_tenant
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_tid UUID;
BEGIN
  BEGIN
    INSERT INTO public.voters (epic_number, applicant_full_name, tenant_id)
    VALUES ('__SMOKE_TEST_EPIC__', 'Smoke Test', NULL)
    RETURNING tenant_id INTO v_tid;

    IF v_tid IS DISTINCT FROM '00000000-0000-4000-8000-000000000001'::uuid THEN
      RAISE EXCEPTION 'M2.4 failed: compatibility trigger did not assign Default Tenant';
    END IF;
    RAISE EXCEPTION '__M24_ROLLBACK_OK__';
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLERRM <> '__M24_ROLLBACK_OK__' THEN
        RAISE;
      END IF;
  END;
END $$;

-- ----------------------------------------------------------------------------
-- M2.5: Chunked Backfill (10,000 rows per batch; preserves all UUIDs & data)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_rows BIGINT;
  v_def  UUID := '00000000-0000-4000-8000-000000000001'::uuid;
BEGIN
  LOOP
    WITH batch AS (
      SELECT id FROM public.voters WHERE tenant_id IS NULL LIMIT 10000
    )
    UPDATE public.voters v
    SET tenant_id = v_def
    FROM batch b
    WHERE v.id = b.id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    EXIT WHEN v_rows = 0;
  END LOOP;

  LOOP
    WITH batch AS (
      SELECT id FROM public.voter_group_summaries WHERE tenant_id IS NULL LIMIT 10000
    )
    UPDATE public.voter_group_summaries s
    SET tenant_id = v_def
    FROM batch b
    WHERE s.id = b.id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    EXIT WHEN v_rows = 0;
  END LOOP;

  UPDATE public.party_workers SET tenant_id = v_def WHERE tenant_id IS NULL;
  UPDATE public.queries SET tenant_id = v_def WHERE tenant_id IS NULL;
END $$;

-- ----------------------------------------------------------------------------
-- M2.6 & M3.1: Pre-Constraint Integrity Verification Gate
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_nulls BIGINT;
  v_dups  BIGINT;
BEGIN
  SELECT
    (SELECT pg_catalog.count(*) FROM public.voters WHERE tenant_id IS NULL)
    + (SELECT pg_catalog.count(*) FROM public.voter_group_summaries WHERE tenant_id IS NULL)
    + (SELECT pg_catalog.count(*) FROM public.party_workers WHERE tenant_id IS NULL)
    + (SELECT pg_catalog.count(*) FROM public.queries WHERE tenant_id IS NULL)
  INTO v_nulls;

  IF v_nulls > 0 THEN
    RAISE EXCEPTION 'M3.1 failed: % rows still have NULL tenant_id', v_nulls;
  END IF;

  SELECT pg_catalog.count(*) INTO v_dups
  FROM (
    SELECT tenant_id, epic_number
    FROM public.voters
    WHERE epic_number IS NOT NULL
    GROUP BY tenant_id, epic_number
    HAVING pg_catalog.count(*) > 1
  ) t;

  IF v_dups > 0 THEN
    RAISE EXCEPTION 'M3.1 failed: % duplicate (tenant_id, epic_number) groups found', v_dups;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- M3.2: Tenant Constraints, Composite PK/FK Targets & Query FK Cleanup
-- ----------------------------------------------------------------------------
ALTER TABLE public.voters ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.voter_group_summaries ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.party_workers ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.queries ALTER COLUMN tenant_id SET NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_voters_tenant') THEN
    ALTER TABLE public.voters
      ADD CONSTRAINT fk_voters_tenant FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE RESTRICT NOT VALID;
  END IF;
  ALTER TABLE public.voters VALIDATE CONSTRAINT fk_voters_tenant;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_voters_tenant_id') THEN
    ALTER TABLE public.voters ADD CONSTRAINT uq_voters_tenant_id UNIQUE (tenant_id, id);
  END IF;

  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'voters_epic_number_unique') THEN
    ALTER TABLE public.voters DROP CONSTRAINT voters_epic_number_unique;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'voters_tenant_epic_unique') THEN
    ALTER TABLE public.voters ADD CONSTRAINT voters_tenant_epic_unique UNIQUE (tenant_id, epic_number);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_summaries_tenant') THEN
    ALTER TABLE public.voter_group_summaries
      ADD CONSTRAINT fk_summaries_tenant FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE NOT VALID;
  END IF;
  ALTER TABLE public.voter_group_summaries VALIDATE CONSTRAINT fk_summaries_tenant;

  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'voter_group_summaries_unique') THEN
    ALTER TABLE public.voter_group_summaries DROP CONSTRAINT voter_group_summaries_unique;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'voter_group_summaries_tenant_unique') THEN
    ALTER TABLE public.voter_group_summaries
      ADD CONSTRAINT voter_group_summaries_tenant_unique UNIQUE (tenant_id, group_type, part_no, item_key);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_party_workers_tenant') THEN
    ALTER TABLE public.party_workers
      ADD CONSTRAINT fk_party_workers_tenant FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE NOT VALID;
  END IF;
  ALTER TABLE public.party_workers VALIDATE CONSTRAINT fk_party_workers_tenant;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_queries_tenant') THEN
    ALTER TABLE public.queries
      ADD CONSTRAINT fk_queries_tenant FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE NOT VALID;
  END IF;
  ALTER TABLE public.queries VALIDATE CONSTRAINT fk_queries_tenant;

  -- Re-point queries.user_id from legacy admins(id) to auth.users(id)
  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'queries_user_id_fkey') THEN
    ALTER TABLE public.queries DROP CONSTRAINT queries_user_id_fkey;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_queries_auth_user') THEN
    ALTER TABLE public.queries
      ADD CONSTRAINT fk_queries_auth_user FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  ALTER TABLE public.queries VALIDATE CONSTRAINT fk_queries_auth_user;
END $$;

-- ----------------------------------------------------------------------------
-- M3.3: Composite Duplicate Group Membership Table (Now voters(tenant_id, id) exists!)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_duplicate_group_members (
  tenant_id  UUID NOT NULL,
  group_id   BIGINT NOT NULL,
  voter_id   UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT pk_dup_group_members PRIMARY KEY (tenant_id, group_id, voter_id),
  CONSTRAINT uq_dup_member_single_group UNIQUE (tenant_id, voter_id),
  CONSTRAINT fk_dup_member_group FOREIGN KEY (tenant_id, group_id)
    REFERENCES public.voter_duplicate_groups (tenant_id, id) ON DELETE CASCADE,
  CONSTRAINT fk_dup_member_voter FOREIGN KEY (tenant_id, voter_id)
    REFERENCES public.voters (tenant_id, id) ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- M3.4: Normalization Function + Self-Test + Internal Version & Derived Helpers
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.norm_person_text(p_input TEXT)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
STRICT
SET search_path = ''
AS $$
  SELECT pg_catalog.lower(
    pg_catalog.btrim(
      pg_catalog.regexp_replace(
        pg_catalog.regexp_replace(
          pg_catalog.translate(
            normalize(COALESCE(p_input, ''), NFC),
            U&'\200B\200C\200D\200E\200F\FEFF\00AD',
            ''
          ),
          '[].,;:''"!?(){}/\\|@#&*~`^+<>=_' || U&'\0964\0965\0970' || '-]+',
          ' ',
          'g'
        ),
        '[[:space:]' || U&'\00A0' || ']+',
        ' ',
        'g'
      )
    ) COLLATE "C"
  );
$$;

-- Verify all 8 Marathi/English test vectors immediately
DO $$
BEGIN
  IF public.norm_person_text('  Shreyas   Tanaji  Jadhav  ') <> 'shreyas tanaji jadhav' THEN
    RAISE EXCEPTION 'norm_person_text vector 1 failed';
  END IF;
  IF public.norm_person_text('Umesh  Kumar,  (Patil).') <> 'umesh kumar patil' THEN
    RAISE EXCEPTION 'norm_person_text vector 2 failed';
  END IF;
  IF public.norm_person_text('A.B. Kulkarni-Deshmukh') <> 'a b kulkarni deshmukh' THEN
    RAISE EXCEPTION 'norm_person_text vector 3 failed';
  END IF;
  IF public.norm_person_text(U&'श्रेयस\200B  तानाजी\200D जाधव\0964') <> 'श्रेयस तानाजी जाधव' THEN
    RAISE EXCEPTION 'norm_person_text vector 4 failed';
  END IF;
  IF public.norm_person_text(U&'डॉ\0970  राजेंद्र  प्र.  शिंदे\0965') <> 'डॉ राजेंद्र प्र शिंदे' THEN
    RAISE EXCEPTION 'norm_person_text vector 5 failed';
  END IF;
  IF public.norm_person_text('सौ. सुनिता   दत्तात्रय  कांबळे') <> 'सौ सुनिता दत्तात्रय कांबळे' THEN
    RAISE EXCEPTION 'norm_person_text vector 6 failed';
  END IF;
  IF public.norm_person_text(U&'क\093C\093E\0902बळे') <> public.norm_person_text('क़ांबळे') THEN
    RAISE EXCEPTION 'norm_person_text vector 7 (NFD/NFC) failed';
  END IF;
  IF public.norm_person_text(U&'राहुल\00A0' || E'\tशर्मा\n') <> 'राहुल शर्मा' THEN
    RAISE EXCEPTION 'norm_person_text vector 8 failed';
  END IF;
END $$;

-- Age Bucket Classifier (`18-25`, `26-35`, `36-45`, `46-59`, `60+`)
CREATE OR REPLACE FUNCTION public._voter_age_bucket(p_age INTEGER)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN p_age IS NULL OR p_age < 18 OR p_age > 120 THEN NULL
    WHEN p_age <= 25 THEN '18-25'
    WHEN p_age <= 35 THEN '26-35'
    WHEN p_age <= 45 THEN '36-45'
    WHEN p_age <= 59 THEN '46-59'
    ELSE '60+'
  END;
$$;

-- Gender Bucket Classifier (`Male`, `Female`, or NULL)
CREATE OR REPLACE FUNCTION public._voter_gender_bucket(p_gender TEXT)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN p_gender IN ('M', 'Male', 'पुरुष') THEN 'Male'
    WHEN p_gender IN ('F', 'Female', 'स्त्री') THEN 'Female'
    ELSE NULL
  END;
$$;

-- Valid non-placeholder normalized house helper
CREATE OR REPLACE FUNCTION public._norm_valid_house(p_house TEXT)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
SET search_path = ''
AS $$
  SELECT CASE
    WHEN public.norm_person_text(COALESCE(p_house, '')) IN ('', '0', 'na', 'n a', 'nil', 'none', 'others', 'unknown', 'null')
      THEN ''
    ELSE public.norm_person_text(COALESCE(p_house, ''))
  END;
$$;

-- Single-Owner Summary Version Incrementer
CREATE OR REPLACE FUNCTION public._bump_tenant_summary_version(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_new_ver BIGINT;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  INSERT INTO public.tenant_version_state (tenant_id, summary_version, updated_at)
  VALUES (p_tenant_id, 1, pg_catalog.now())
  ON CONFLICT (tenant_id) DO UPDATE
    SET summary_version = public.tenant_version_state.summary_version + 1,
        updated_at = pg_catalog.now()
  RETURNING summary_version INTO v_new_ver;

  RETURN v_new_ver;
END;
$$;

-- Canonical Anchor-Bounded Duplicate Cluster Builder for a Voter Set
CREATE OR REPLACE FUNCTION public._compute_duplicate_clusters_for_voters(
  p_tenant_id UUID,
  p_voter_ids UUID[] DEFAULT NULL
)
RETURNS TABLE (
  duplicate_key       TEXT,
  display_name_mr     TEXT,
  display_name_en     TEXT,
  display_relation_mr TEXT,
  display_relation_en TEXT,
  gender              TEXT,
  age_min             INTEGER,
  age_max             INTEGER,
  confidence          TEXT,
  voter_count         BIGINT,
  member_vids         UUID[]
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  RETURN QUERY
  WITH RECURSIVE base AS (
    SELECT
      v.id,
      v.part_no::text AS part_no,
      v.slnoinpart::integer AS slnoinpart,
      v.age::integer AS age,
      COALESCE(NULLIF(pg_catalog.btrim(v.applicant_full_name), ''), v.applicant_full_name_l1, '')::text AS disp_name_mr,
      NULLIF(pg_catalog.btrim(v.applicant_full_name_l1), '')::text AS disp_name_en,
      COALESCE(NULLIF(pg_catalog.btrim(v.relation_full_name), ''), v.relation_full_name_l1, '')::text AS disp_rel_mr,
      NULLIF(pg_catalog.btrim(v.relation_full_name_l1), '')::text AS disp_rel_en,
      public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.applicant_full_name), ''), v.applicant_full_name_l1, ''))::text AS n_name,
      public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.relation_full_name), ''), v.relation_full_name_l1, ''))::text AS n_rel,
      pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v.gender, '')), 1, 1) COLLATE "C")::text AS n_gender,
      public._norm_valid_house(v.house_number)::text AS n_house
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.is_dead IS NOT TRUE
      AND (p_voter_ids IS NULL OR v.id = ANY(p_voter_ids))
  ),
  classified AS (
    SELECT
      b.*,
      CASE
        WHEN b.n_name = '' OR b.n_gender NOT IN ('M', 'F', 'O') THEN NULL
        WHEN b.n_rel <> '' AND b.age BETWEEN 18 AND 120 THEN 'EXACT_PERSON'
        WHEN b.n_rel <> '' AND b.age IS NULL AND b.n_house <> '' THEN 'NULL_AGE_HOUSE'
        WHEN b.n_rel = '' AND b.age BETWEEN 18 AND 120 AND b.n_house <> ''
             AND pg_catalog.array_length(pg_catalog.string_to_array(b.n_name, ' '), 1) >= 2 THEN 'HOUSEHOLD_EXACT'
        ELSE NULL
      END::text AS p_mode
    FROM base b
  ),
  eligible AS (
    SELECT
      c.*,
      CASE c.p_mode
        WHEN 'EXACT_PERSON'    THEN 'P|' || c.n_name || '|' || c.n_rel || '|' || c.n_gender
        WHEN 'NULL_AGE_HOUSE'  THEN 'N|' || c.n_name || '|' || c.n_rel || '|' || c.n_gender || '|' || c.n_house
        WHEN 'HOUSEHOLD_EXACT' THEN 'H|' || c.n_name || '|' || c.n_gender || '|' || c.n_house
      END::text AS base_key,
      CASE c.p_mode
        WHEN 'HOUSEHOLD_EXACT' THEN 2
        WHEN 'EXACT_PERSON' THEN 4
        ELSE 0
      END::integer AS max_spread
    FROM classified c
    WHERE c.p_mode IS NOT NULL
  ),
  -- Prune unique singletons before recursive anchor walk (cannot form size >= 2 groups)
  multi_candidates AS (
    SELECT
      e.*,
      pg_catalog.count(*) OVER (PARTITION BY e.base_key) AS key_pop
    FROM eligible e
  ),
  ordered AS (
    SELECT
      m.base_key,
      pg_catalog.row_number() OVER (
        PARTITION BY m.base_key
        ORDER BY m.age ASC NULLS LAST, m.part_no ASC NULLS LAST, m.slnoinpart ASC NULLS LAST, m.id ASC
      )::integer AS rn,
      m.id,
      m.part_no,
      m.slnoinpart,
      m.age,
      m.max_spread,
      m.p_mode,
      m.disp_name_mr,
      m.disp_name_en,
      m.disp_rel_mr,
      m.disp_rel_en,
      m.n_gender,
      m.n_house
    FROM multi_candidates m
    WHERE m.key_pop >= 2
  ),
  -- Recursive anchor clustering guaranteeing strict bounded total age_max - age_min <= max_spread
  walk AS (
    SELECT
      o.base_key, o.rn, o.id, o.part_no, o.slnoinpart, o.age, o.max_spread, o.p_mode,
      o.disp_name_mr, o.disp_name_en, o.disp_rel_mr, o.disp_rel_en, o.n_gender, o.n_house,
      o.age::integer AS anchor_age,
      1::integer AS cluster_seq
    FROM ordered o
    WHERE o.rn = 1
    UNION ALL
    SELECT
      o.base_key, o.rn, o.id, o.part_no, o.slnoinpart, o.age, o.max_spread, o.p_mode,
      o.disp_name_mr, o.disp_name_en, o.disp_rel_mr, o.disp_rel_en, o.n_gender, o.n_house,
      CASE
        WHEN o.p_mode = 'NULL_AGE_HOUSE' THEN NULL::integer
        WHEN (o.age - w.anchor_age) > o.max_spread THEN o.age
        ELSE w.anchor_age
      END::integer AS anchor_age,
      CASE
        WHEN o.p_mode = 'NULL_AGE_HOUSE' THEN w.cluster_seq
        WHEN (o.age - w.anchor_age) > o.max_spread THEN w.cluster_seq + 1
        ELSE w.cluster_seq
      END::integer AS cluster_seq
    FROM ordered o
    JOIN walk w ON w.base_key = o.base_key AND o.rn = w.rn + 1
  ),
  grouped AS (
    SELECT
      (w.base_key || '|' || w.cluster_seq::text)::text AS duplicate_key,
      pg_catalog.min(w.disp_name_mr)::text AS display_name_mr,
      pg_catalog.max(w.disp_name_en)::text AS display_name_en,
      pg_catalog.min(NULLIF(w.disp_rel_mr, ''))::text AS display_relation_mr,
      pg_catalog.max(w.disp_rel_en)::text AS display_relation_en,
      pg_catalog.min(w.n_gender)::text AS gender,
      pg_catalog.min(w.age)::integer AS age_min,
      pg_catalog.max(w.age)::integer AS age_max,
      (CASE
        WHEN pg_catalog.min(w.p_mode) = 'HOUSEHOLD_EXACT' THEN 'HOUSEHOLD_EXACT'
        WHEN pg_catalog.min(w.p_mode) = 'NULL_AGE_HOUSE'  THEN 'MEDIUM'
        WHEN (pg_catalog.max(w.age) - pg_catalog.min(w.age)) <= 2 THEN 'HIGH'
        WHEN pg_catalog.count(DISTINCT NULLIF(w.n_house, '')) = 1
             AND pg_catalog.max(w.n_house) <> '' THEN 'HIGH'
        ELSE 'MEDIUM'
      END)::text AS confidence,
      pg_catalog.count(*)::bigint AS voter_count,
      pg_catalog.array_agg(w.id ORDER BY w.part_no ASC NULLS LAST, w.slnoinpart ASC NULLS LAST, w.id ASC)::uuid[] AS member_vids
    FROM walk w
    GROUP BY w.base_key, w.cluster_seq
    HAVING pg_catalog.count(*) >= 2
  )
  SELECT * FROM grouped;
END;
$$;

-- Incremental Slice-Wide Duplicate Reconciler (No pg_temp, BIGINT counters, strict lock order)
CREATE OR REPLACE FUNCTION public._reconcile_voter_duplicate_state(
  p_tenant_id     UUID,
  p_voter_id      UUID,
  p_old_norm_name TEXT,
  p_old_gender    TEXT,
  p_new_norm_name TEXT,
  p_new_gender    TEXT
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_slice_vids    UUID[]   := ARRAY[]::UUID[];
  v_affected_gids BIGINT[] := ARRAY[]::BIGINT[];
  v_all_vids      UUID[]   := ARRAY[]::UUID[];
  v_map_vids      UUID[]   := ARRAY[]::UUID[];
  v_map_gids      BIGINT[] := ARRAY[]::BIGINT[];
  v_retained_gids BIGINT[] := ARRAY[]::BIGINT[];
  v_cleanup_gids  BIGINT[] := ARRAY[]::BIGINT[];
  v_before_count  BIGINT   := 0;
  v_after_count   BIGINT   := 0;
  v_net_delta     BIGINT   := 0;
  v_target_gid    BIGINT;
  v_rec           RECORD;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  -- Step 3 (voters): Discover & lock all eligible rows matching old/new slices
  SELECT COALESCE(pg_catalog.array_agg(v.id ORDER BY v.id ASC), ARRAY[]::UUID[])
  INTO v_slice_vids
  FROM public.voters v
  WHERE v.tenant_id = p_tenant_id
    AND v.is_dead IS NOT TRUE
    AND (
      (COALESCE(p_old_norm_name, '') <> '' AND COALESCE(p_old_gender, '') IN ('M', 'F', 'O')
       AND public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.applicant_full_name), ''), v.applicant_full_name_l1)) = p_old_norm_name
       AND pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v.gender, '')), 1, 1) COLLATE "C") = p_old_gender)
      OR
      (COALESCE(p_new_norm_name, '') <> '' AND COALESCE(p_new_gender, '') IN ('M', 'F', 'O')
       AND public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.applicant_full_name), ''), v.applicant_full_name_l1)) = p_new_norm_name
       AND pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v.gender, '')), 1, 1) COLLATE "C") = p_new_gender)
    );

  IF pg_catalog.array_length(v_slice_vids, 1) IS NOT NULL THEN
    PERFORM v.id
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id AND v.id = ANY(v_slice_vids)
    ORDER BY v.id ASC
    FOR UPDATE;
  END IF;

  -- Step 4 Batch 1 (members): Lock target & slice membership rows
  PERFORM m.voter_id
  FROM public.voter_duplicate_group_members m
  WHERE m.tenant_id = p_tenant_id
    AND (m.voter_id = p_voter_id OR m.voter_id = ANY(v_slice_vids))
  ORDER BY m.tenant_id ASC, m.group_id ASC, m.voter_id ASC
  FOR UPDATE;

  SELECT COALESCE(pg_catalog.array_agg(DISTINCT m.group_id ORDER BY m.group_id ASC), ARRAY[]::BIGINT[])
  INTO v_affected_gids
  FROM public.voter_duplicate_group_members m
  WHERE m.tenant_id = p_tenant_id
    AND (m.voter_id = p_voter_id OR m.voter_id = ANY(v_slice_vids));

  -- Step 4 Batch 2 (members): Lock ALL remaining members of affected groups & save local array map
  IF pg_catalog.array_length(v_affected_gids, 1) IS NOT NULL THEN
    PERFORM m.voter_id
    FROM public.voter_duplicate_group_members m
    WHERE m.tenant_id = p_tenant_id AND m.group_id = ANY(v_affected_gids)
    ORDER BY m.tenant_id ASC, m.group_id ASC, m.voter_id ASC
    FOR UPDATE;

    SELECT COALESCE(pg_catalog.array_agg(m.voter_id ORDER BY m.group_id ASC, m.voter_id ASC), ARRAY[]::UUID[]),
           COALESCE(pg_catalog.array_agg(m.group_id ORDER BY m.group_id ASC, m.voter_id ASC), ARRAY[]::BIGINT[])
    INTO v_map_vids, v_map_gids
    FROM public.voter_duplicate_group_members m
    WHERE m.tenant_id = p_tenant_id AND m.group_id = ANY(v_affected_gids);
  END IF;

  v_all_vids := ARRAY(
    SELECT DISTINCT x
    FROM pg_catalog.unnest(v_slice_vids || v_map_vids || ARRAY[p_voter_id]) AS x
    WHERE x IS NOT NULL
    ORDER BY x ASC
  );

  -- Delete affected membership rows BEFORE touching parent groups
  DELETE FROM public.voter_duplicate_group_members m
  WHERE m.tenant_id = p_tenant_id
    AND (m.group_id = ANY(v_affected_gids) OR m.voter_id = ANY(v_all_vids));

  -- Step 5 (duplicate_groups): Lock affected prior groups & capture exact BIGINT before count
  IF pg_catalog.array_length(v_affected_gids, 1) IS NOT NULL THEN
    PERFORM g.id
    FROM public.voter_duplicate_groups g
    WHERE g.tenant_id = p_tenant_id AND g.id = ANY(v_affected_gids)
    ORDER BY g.id ASC
    FOR UPDATE;
    GET DIAGNOSTICS v_before_count = ROW_COUNT;
  END IF;

  -- Recompute clusters & assign unique lowest eligible previous_group_id
  FOR v_rec IN
    SELECT c.*
    FROM public._compute_duplicate_clusters_for_voters(p_tenant_id, v_all_vids) c
    ORDER BY c.duplicate_key ASC
  LOOP
    SELECT pg_catalog.min(m.previous_group_id)
    INTO v_target_gid
    FROM pg_catalog.unnest(v_map_vids, v_map_gids) AS m(voter_id, previous_group_id)
    WHERE m.voter_id = ANY(v_rec.member_vids)
      AND m.previous_group_id IS NOT NULL
      AND NOT (m.previous_group_id = ANY(v_retained_gids));

    IF v_target_gid IS NOT NULL THEN
      v_retained_gids := pg_catalog.array_append(v_retained_gids, v_target_gid);
      UPDATE public.voter_duplicate_groups g
      SET duplicate_key       = v_rec.duplicate_key,
          display_name_mr     = v_rec.display_name_mr,
          display_name_en     = v_rec.display_name_en,
          display_relation_mr = v_rec.display_relation_mr,
          display_relation_en = v_rec.display_relation_en,
          gender              = v_rec.gender,
          age_min             = v_rec.age_min,
          age_max             = v_rec.age_max,
          confidence          = v_rec.confidence,
          voter_count         = v_rec.voter_count
      WHERE g.tenant_id = p_tenant_id AND g.id = v_target_gid;
    ELSE
      INSERT INTO public.voter_duplicate_groups (
        tenant_id, duplicate_key, display_name_mr, display_name_en,
        display_relation_mr, display_relation_en, gender,
        age_min, age_max, confidence, voter_count
      ) VALUES (
        p_tenant_id, v_rec.duplicate_key, v_rec.display_name_mr, v_rec.display_name_en,
        v_rec.display_relation_mr, v_rec.display_relation_en, v_rec.gender,
        v_rec.age_min, v_rec.age_max, v_rec.confidence, v_rec.voter_count
      )
      RETURNING id INTO v_target_gid;
    END IF;

    INSERT INTO public.voter_duplicate_group_members (tenant_id, group_id, voter_id)
    SELECT p_tenant_id, v_target_gid, x
    FROM pg_catalog.unnest(v_rec.member_vids) AS x;

    v_after_count := v_after_count + 1;
  END LOOP;

  -- Clean up all un-retained prior groups deterministically
  v_cleanup_gids := ARRAY(
    SELECT x FROM pg_catalog.unnest(v_affected_gids) AS x
    EXCEPT
    SELECT y FROM pg_catalog.unnest(v_retained_gids) AS y
    ORDER BY x ASC
  );
  IF pg_catalog.array_length(v_cleanup_gids, 1) IS NOT NULL THEN
    DELETE FROM public.voter_duplicate_groups g
    WHERE g.tenant_id = p_tenant_id AND g.id = ANY(v_cleanup_gids);
  END IF;

  v_net_delta := v_after_count - v_before_count;
  RETURN v_net_delta;
END;
$$;

-- Helper: Extract all 9 group keys (both 'ALL' & booth part_no) for a single voter row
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
AS $$
  WITH base AS (
    SELECT
      COALESCE(NULLIF(pg_catalog.btrim(p_row.part_no), ''), 'Others') AS p_no,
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
      COALESCE(NULLIF(pg_catalog.btrim(p_row.nagar), ''), 'Others') AS v_nagar,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.profession), ''), 'Others') AS v_prof,
      COALESCE(NULLIF(pg_catalog.btrim(p_row.society), ''), 'Others') AS v_soc
  ),
  raw_items AS (
    SELECT 'last_name'::text AS gt, b.ln_mr AS ik, b.ln_mr AS il, b.ln_en AS ile, b.p_no FROM base b WHERE b.ln_mr <> ''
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
    SELECT 'nagar', b.v_nagar, b.v_nagar, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'profession', b.v_prof, b.v_prof, NULL::text, b.p_no FROM base b
    UNION ALL
    SELECT 'society', b.v_soc, b.v_soc, NULL::text, b.p_no FROM base b
  )
  SELECT r.gt, 'ALL'::text AS part_no, r.ik, r.il, r.ile FROM raw_items r
  UNION ALL
  SELECT r.gt, r.p_no AS part_no, r.ik, r.il, r.ile FROM raw_items r;
$$;

-- Helper: Synchronous 9-group incremental summary deltas with deterministic MAX English label parity
CREATE OR REPLACE FUNCTION public._apply_voter_summary_deltas(
  p_tenant_id UUID,
  p_old_row   public.voters,
  p_new_row   public.voters
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_rec        RECORD;
  v_rem_count  BIGINT;
  v_cur_en     TEXT;
  v_recomp_en  TEXT;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  -- Apply net deltas per (group_type, part_no, item_key) sorted deterministically (Step 6)
  FOR v_rec IN
    WITH old_k AS (
      SELECT group_type, part_no, item_key, item_label, item_label_en
      FROM public._extract_voter_group_keys(p_old_row)
      WHERE p_old_row.id IS NOT NULL
    ),
    new_k AS (
      SELECT group_type, part_no, item_key, item_label, item_label_en
      FROM public._extract_voter_group_keys(p_new_row)
      WHERE p_new_row.id IS NOT NULL
    ),
    combined AS (
      SELECT group_type, part_no, item_key, item_label, NULL::text AS add_en, item_label_en AS rem_en, -1::bigint AS delta
      FROM old_k
      UNION ALL
      SELECT group_type, part_no, item_key, item_label, item_label_en AS add_en, NULL::text AS rem_en, 1::bigint AS delta
      FROM new_k
    )
    SELECT
      group_type, part_no, item_key,
      pg_catalog.max(item_label) AS item_label,
      pg_catalog.max(add_en COLLATE "C") AS add_en,
      pg_catalog.max(rem_en COLLATE "C") AS rem_en,
      pg_catalog.sum(delta)::bigint AS net_delta
    FROM combined
    GROUP BY group_type, part_no, item_key
    HAVING pg_catalog.sum(delta) <> 0
        OR pg_catalog.max(add_en COLLATE "C") IS DISTINCT FROM pg_catalog.max(rem_en COLLATE "C")
    ORDER BY group_type ASC, part_no ASC, item_key ASC
  LOOP
    IF v_rec.net_delta > 0 THEN
      INSERT INTO public.voter_group_summaries (
        tenant_id, group_type, part_no, item_key, item_label, item_label_en, voter_count, updated_at
      ) VALUES (
        p_tenant_id, v_rec.group_type, v_rec.part_no, v_rec.item_key, v_rec.item_label, v_rec.add_en, v_rec.net_delta, pg_catalog.now()
      )
      ON CONFLICT (tenant_id, group_type, part_no, item_key) DO UPDATE
        SET voter_count   = public.voter_group_summaries.voter_count + EXCLUDED.voter_count,
            item_label_en = GREATEST(public.voter_group_summaries.item_label_en COLLATE "C", EXCLUDED.item_label_en COLLATE "C"),
            updated_at    = pg_catalog.now();
    ELSE
      -- net_delta = -1 OR net_delta = 0 with potential English label change
      IF v_rec.net_delta < 0 THEN
        UPDATE public.voter_group_summaries s
        SET voter_count = s.voter_count + v_rec.net_delta,
            updated_at  = pg_catalog.now()
        WHERE s.tenant_id = p_tenant_id
          AND s.group_type = v_rec.group_type
          AND s.part_no = v_rec.part_no
          AND s.item_key = v_rec.item_key
        RETURNING s.voter_count, s.item_label_en INTO v_rem_count, v_cur_en;

        IF v_rem_count IS NOT NULL AND v_rem_count <= 0 THEN
          DELETE FROM public.voter_group_summaries s
          WHERE s.tenant_id = p_tenant_id
            AND s.group_type = v_rec.group_type
            AND s.part_no = v_rec.part_no
            AND s.item_key = v_rec.item_key;
          CONTINUE;
        END IF;
      ELSE
        SELECT s.voter_count, s.item_label_en INTO v_rem_count, v_cur_en
        FROM public.voter_group_summaries s
        WHERE s.tenant_id = p_tenant_id
          AND s.group_type = v_rec.group_type
          AND s.part_no = v_rec.part_no
          AND s.item_key = v_rec.item_key
        FOR UPDATE;
      END IF;

      -- Deterministic MAX(en_col) recomputation whenever the removed/changed voter held the active MAX English label
      IF v_rec.group_type IN ('last_name', 'address')
         AND COALESCE(v_rem_count, 0) > 0
         AND (
           (v_rec.add_en IS NOT NULL AND (v_cur_en IS NULL OR v_rec.add_en COLLATE "C" > v_cur_en COLLATE "C"))
           OR (v_rec.rem_en IS NOT NULL AND v_cur_en IS NOT DISTINCT FROM v_rec.rem_en)
         ) THEN
        IF v_rec.group_type = 'last_name' THEN
          SELECT pg_catalog.max(
            NULLIF(pg_catalog.btrim(COALESCE(
              NULLIF(pg_catalog.btrim(v.applicant_last_name_l1), ''),
              pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name_l1, '')), ' ',
                GREATEST(pg_catalog.array_length(pg_catalog.string_to_array(pg_catalog.btrim(COALESCE(v.applicant_full_name_l1, '')), ' '), 1), 1))
            )), '') COLLATE "C"
          ) INTO v_recomp_en
          FROM public.voters v
          WHERE v.tenant_id = p_tenant_id
            AND (v_rec.part_no = 'ALL' OR COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') = v_rec.part_no)
            AND pg_catalog.btrim(COALESCE(
              NULLIF(pg_catalog.btrim(v.applicant_last_name), ''),
              pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' ',
                GREATEST(pg_catalog.array_length(pg_catalog.string_to_array(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' '), 1), 1))
            )) = v_rec.item_key;
        ELSE
          SELECT pg_catalog.max(NULLIF(pg_catalog.btrim(COALESCE(v.v_address_l1, '')), '') COLLATE "C")
          INTO v_recomp_en
          FROM public.voters v
          WHERE v.tenant_id = p_tenant_id
            AND (v_rec.part_no = 'ALL' OR COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') = v_rec.part_no)
            AND pg_catalog.btrim(COALESCE(NULLIF(pg_catalog.btrim(v.v_address), ''), NULLIF(pg_catalog.btrim(v.v_address_l1), ''), '')) = v_rec.item_key;
        END IF;

        UPDATE public.voter_group_summaries s
        SET item_label_en = v_recomp_en,
            updated_at    = pg_catalog.now()
        WHERE s.tenant_id = p_tenant_id
          AND s.group_type = v_rec.group_type
          AND s.part_no = v_rec.part_no
          AND s.item_key = v_rec.item_key;
      END IF;
    END IF;
  END LOOP;
END;
$$;

-- Helper: Synchronous Dashboard Stats Delta (exact 18-25, 26-35, 36-45, 46-59, 60+ parity)
CREATE OR REPLACE FUNCTION public._apply_dashboard_deltas(
  p_tenant_id       UUID,
  p_old_row         public.voters,
  p_new_row         public.voters,
  p_dup_group_delta BIGINT DEFAULT 0
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total_d   BIGINT := (CASE WHEN p_new_row.id IS NOT NULL THEN 1 ELSE 0 END) - (CASE WHEN p_old_row.id IS NOT NULL THEN 1 ELSE 0 END);
  v_voted_d   BIGINT := (CASE WHEN p_new_row.id IS NOT NULL AND (p_new_row.has_voted IS TRUE OR p_new_row.favor_status = 'voted') THEN 1 ELSE 0 END)
                      - (CASE WHEN p_old_row.id IS NOT NULL AND (p_old_row.has_voted IS TRUE OR p_old_row.favor_status = 'voted') THEN 1 ELSE 0 END);
  v_spec_d    BIGINT := (CASE WHEN p_new_row.id IS NOT NULL AND p_new_row.is_special IS TRUE THEN 1 ELSE 0 END)
                      - (CASE WHEN p_old_row.id IS NOT NULL AND p_old_row.is_special IS TRUE THEN 1 ELSE 0 END);
  v_old_ab    TEXT   := CASE WHEN p_old_row.id IS NOT NULL THEN public._voter_age_bucket(p_old_row.age) ELSE NULL END;
  v_new_ab    TEXT   := CASE WHEN p_new_row.id IS NOT NULL THEN public._voter_age_bucket(p_new_row.age) ELSE NULL END;
  v_old_gb    TEXT   := CASE WHEN p_old_row.id IS NOT NULL THEN public._voter_gender_bucket(p_old_row.gender) ELSE NULL END;
  v_new_gb    TEXT   := CASE WHEN p_new_row.id IS NOT NULL THEN public._voter_gender_bucket(p_new_row.gender) ELSE NULL END;
  v_cur_stats JSONB;
  v_cur_tot   BIGINT;
  v_ab        TEXT;
  v_gb        TEXT;
  v_val       BIGINT;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  IF v_total_d = 0 AND v_voted_d = 0 AND v_spec_d = 0 AND COALESCE(p_dup_group_delta, 0) = 0
     AND v_old_ab IS NOT DISTINCT FROM v_new_ab AND v_old_gb IS NOT DISTINCT FROM v_new_gb THEN
    RETURN;
  END IF;

  SELECT ds.stats, ds.total_voters INTO v_cur_stats, v_cur_tot
  FROM public.voter_dashboard_stats ds
  WHERE ds.tenant_id = p_tenant_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  IF v_old_ab IS DISTINCT FROM v_new_ab THEN
    IF v_old_ab IS NOT NULL THEN
      v_val := GREATEST(COALESCE((v_cur_stats #>> ARRAY['age_groups', v_old_ab])::bigint, 0) - 1, 0);
      v_cur_stats := pg_catalog.jsonb_set(v_cur_stats, ARRAY['age_groups', v_old_ab], pg_catalog.to_jsonb(v_val));
    END IF;
    IF v_new_ab IS NOT NULL THEN
      v_val := COALESCE((v_cur_stats #>> ARRAY['age_groups', v_new_ab])::bigint, 0) + 1;
      v_cur_stats := pg_catalog.jsonb_set(v_cur_stats, ARRAY['age_groups', v_new_ab], pg_catalog.to_jsonb(v_val));
    END IF;
  END IF;

  IF v_old_gb IS DISTINCT FROM v_new_gb THEN
    IF v_old_gb IS NOT NULL THEN
      v_val := GREATEST(COALESCE((v_cur_stats #>> ARRAY['gender_groups', v_old_gb])::bigint, 0) - 1, 0);
      v_cur_stats := pg_catalog.jsonb_set(v_cur_stats, ARRAY['gender_groups', v_old_gb], pg_catalog.to_jsonb(v_val));
    END IF;
    IF v_new_gb IS NOT NULL THEN
      v_val := COALESCE((v_cur_stats #>> ARRAY['gender_groups', v_new_gb])::bigint, 0) + 1;
      v_cur_stats := pg_catalog.jsonb_set(v_cur_stats, ARRAY['gender_groups', v_new_gb], pg_catalog.to_jsonb(v_val));
    END IF;
  END IF;

  v_cur_tot := GREATEST(v_cur_tot + v_total_d, 0);
  v_cur_stats := pg_catalog.jsonb_set(v_cur_stats, ARRAY['total_voters'], pg_catalog.to_jsonb(v_cur_tot));

  UPDATE public.voter_dashboard_stats ds
  SET total_voters          = v_cur_tot,
      voted_count           = GREATEST(ds.voted_count + v_voted_d, 0),
      special_count         = GREATEST(ds.special_count + v_spec_d, 0),
      duplicate_group_count = GREATEST(ds.duplicate_group_count + COALESCE(p_dup_group_delta, 0), 0),
      stats                 = v_cur_stats,
      updated_at            = pg_catalog.now()
  WHERE ds.tenant_id = p_tenant_id;
END;
$$;

-- Full Tenant Summary + Duplicate + Dashboard Rebuild Core (Locked Internal Helper)
CREATE OR REPLACE FUNCTION public._refresh_tenant_summaries_core(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_total_voters BIGINT := 0;
  v_voted_count  BIGINT := 0;
  v_spec_count   BIGINT := 0;
  v_dup_groups   BIGINT := 0;
  v_sum_rows     BIGINT := 0;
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

  -- Acquire Lock 1 (EXCLUSIVE) -> Lock 2 (EXCLUSIVE)
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  INSERT INTO public._internal_rebuild_locks (tenant_id, backend_pid, locked_at)
  VALUES (p_tenant_id, pg_catalog.pg_backend_pid(), pg_catalog.now())
  ON CONFLICT (tenant_id) DO UPDATE
    SET backend_pid = EXCLUDED.backend_pid,
        locked_at   = EXCLUDED.locked_at;

  -- Rebuild Step 4 -> Step 5: Clear & rebuild duplicate memberships and groups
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

  -- Rebuild Step 6: Clear & rebuild all 9 voter_group_summaries for p_tenant_id ONLY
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

  -- Rebuild Step 7: Compute voter_dashboard_stats (18-25, 26-35, 36-45, 46-59, 60+)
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

  -- Clear internal lock marker & bump summary_version ONCE at completion
  DELETE FROM public._internal_rebuild_locks WHERE tenant_id = p_tenant_id;
  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  RETURN pg_catalog.jsonb_build_object(
    'status', 'ok',
    'tenant_id', p_tenant_id,
    'total_voters', v_total_voters,
    'summary_rows', v_sum_rows,
    'duplicate_groups', v_dup_groups,
    'summary_version', v_new_ver
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- M3.5: Atomic Dashboard Stats Swap + Temporary Pre-M5 Compatibility Wrapper
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'voter_dashboard_stats' AND column_name = 'id'
  ) THEN
    CREATE TABLE IF NOT EXISTS public.voter_dashboard_stats_v2 (
      tenant_id             UUID PRIMARY KEY REFERENCES public.tenants(id) ON DELETE CASCADE,
      stats                 JSONB NOT NULL,
      total_voters          BIGINT NOT NULL DEFAULT 0,
      voted_count           BIGINT NOT NULL DEFAULT 0,
      special_count         BIGINT NOT NULL DEFAULT 0,
      duplicate_group_count BIGINT NOT NULL DEFAULT 0,
      updated_at            TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
    );

    INSERT INTO public.voter_dashboard_stats_v2 (tenant_id, stats, updated_at)
    SELECT '00000000-0000-4000-8000-000000000001'::uuid, s.stats, s.updated_at
    FROM public.voter_dashboard_stats s
    WHERE s.id = 1
    ON CONFLICT (tenant_id) DO NOTHING;

    ALTER TABLE public.voter_dashboard_stats RENAME TO _bak_voter_dashboard_stats;
    ALTER TABLE public.voter_dashboard_stats_v2 RENAME TO voter_dashboard_stats;
  END IF;
END $$;

-- M3.5 -> M5 temporary backward-compatible get_voter_statistics() (dropped in M5)
CREATE OR REPLACE FUNCTION public.get_voter_statistics()
RETURNS JSON
LANGUAGE SQL
STABLE
SET search_path = ''
AS $$
  SELECT COALESCE(
    (SELECT ds.stats::json FROM public.voter_dashboard_stats ds
     WHERE ds.tenant_id = '00000000-0000-4000-8000-000000000001'::uuid),
    pg_catalog.json_build_object('total_voters', 0)
  );
$$;

-- Tenant-prefixed composite indexes + normalized candidate lookup index
CREATE INDEX IF NOT EXISTS idx_voters_tenant_slno_id
  ON public.voters (tenant_id, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_age_slno
  ON public.voters (tenant_id, age, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_gender_age
  ON public.voters (tenant_id, gender, age, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_part_slno
  ON public.voters (tenant_id, part_no, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_last_name
  ON public.voters (tenant_id, applicant_last_name, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_house_number
  ON public.voters (tenant_id, house_number, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_address
  ON public.voters (tenant_id, v_address, slnoinpart ASC NULLS LAST, id ASC);
CREATE INDEX IF NOT EXISTS idx_voters_tenant_special
  ON public.voters (tenant_id, applicant_full_name, id) WHERE is_special = true;
CREATE INDEX IF NOT EXISTS idx_voters_tenant_dead
  ON public.voters (tenant_id, id) WHERE is_dead = true;
CREATE INDEX IF NOT EXISTS idx_voters_tenant_voted
  ON public.voters (tenant_id, id) WHERE has_voted = true OR favor_status = 'voted';
CREATE INDEX IF NOT EXISTS idx_voters_dup_lookup
  ON public.voters (
    tenant_id,
    (public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(applicant_full_name), ''), applicant_full_name_l1))),
    (pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(gender, '')), 1, 1) COLLATE "C"))
  )
  WHERE is_dead IS NOT TRUE;
CREATE INDEX IF NOT EXISTS idx_group_summaries_tenant_cursor
  ON public.voter_group_summaries (tenant_id, group_type, part_no, voter_count DESC, id ASC);

-- Rebuild Default Tenant summaries, duplicate groups & dashboard stats immediately!
SELECT public._refresh_tenant_summaries_core('00000000-0000-4000-8000-000000000001'::uuid);

-- M3 Verification Summary
SELECT
  (SELECT pg_catalog.count(*) FROM public.voters WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid) AS default_voters,
  (SELECT pg_catalog.count(*) FROM public.voters WHERE tenant_id IS NULL) AS null_tenants,
  (SELECT ds.duplicate_group_count FROM public.voter_dashboard_stats ds WHERE ds.tenant_id = '00000000-0000-4000-8000-000000000001'::uuid) AS dup_groups,
  (SELECT pg_catalog.count(*) FROM (
    SELECT g.id
    FROM public.voter_duplicate_groups g
    LEFT JOIN public.voter_duplicate_group_members m ON m.tenant_id = g.tenant_id AND m.group_id = g.id
    GROUP BY g.tenant_id, g.id, g.voter_count
    HAVING g.voter_count <> pg_catalog.count(m.voter_id) OR pg_catalog.count(m.voter_id) < 2
  ) z) AS mismatched_dup_groups;
