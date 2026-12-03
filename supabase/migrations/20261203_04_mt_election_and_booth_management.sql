-- ============================================================================
-- M6: Election Management & Booth Management (Multi-Tenant RLS + Hardened RPCs)
-- Prerequisite: M1-M5 completed on wqmemdlmamqojtmzcoja
-- Preserves:
--   - Strict tenant_id RLS isolation
--   - Zero direct authenticated writes on voters (all writes via SECURITY DEFINER RPCs)
--   - Zero dynamic EXECUTE inside SECURITY DEFINER (Audit A6 compliant)
--   - Zero service_role direct table SELECT/UPDATE privileges (Audit A2.2 compliant)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Multi-Tenant Prabhag Problems Table
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.prabhag_problems (
  id               UUID PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  tenant_id        UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  prabhag          TEXT NOT NULL,
  title            TEXT,
  description      TEXT NOT NULL,
  status           TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'In Progress', 'Solved')),
  reported_by      UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  reported_by_name TEXT,
  solved_by        TEXT,
  solved_at        TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX IF NOT EXISTS idx_prabhag_problems_tenant_created
  ON public.prabhag_problems (tenant_id, status, created_at DESC);

DROP TRIGGER IF EXISTS trg_guard_prabhag_problems_tenant ON public.prabhag_problems;
CREATE TRIGGER trg_guard_prabhag_problems_tenant
  BEFORE UPDATE ON public.prabhag_problems
  FOR EACH ROW EXECUTE FUNCTION public.trg_guard_immutable_tenant_id();

DROP TRIGGER IF EXISTS update_prabhag_problems_updated_at ON public.prabhag_problems;
CREATE TRIGGER update_prabhag_problems_updated_at
  BEFORE UPDATE ON public.prabhag_problems
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

ALTER TABLE public.prabhag_problems ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS prabhag_problems_select ON public.prabhag_problems;
CREATE POLICY prabhag_problems_select ON public.prabhag_problems
  FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

DROP POLICY IF EXISTS prabhag_problems_insert ON public.prabhag_problems;
CREATE POLICY prabhag_problems_insert ON public.prabhag_problems
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_tenant_role(tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN'])
    AND (reported_by IS NULL OR reported_by = (SELECT auth.uid()))
  );

DROP POLICY IF EXISTS prabhag_problems_update ON public.prabhag_problems;
CREATE POLICY prabhag_problems_update ON public.prabhag_problems
  FOR UPDATE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']))
  WITH CHECK (public.has_tenant_role(tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']));

DROP POLICY IF EXISTS prabhag_problems_delete ON public.prabhag_problems;
CREATE POLICY prabhag_problems_delete ON public.prabhag_problems
  FOR DELETE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

REVOKE ALL ON public.prabhag_problems FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.prabhag_problems TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. Booth Management & Election Read RPCs (SECURITY INVOKER — RLS enforced)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_tenant_booth_voting_stats(
  p_tenant_id UUID,
  p_part_no   TEXT DEFAULT 'ALL'
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_part    TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_total   BIGINT := 0;
  v_voted   BIGINT := 0;
  v_pending BIGINT := 0;
BEGIN
  IF v_part = 'ALL' OR pg_catalog.lower(v_part) = 'all' THEN
    SELECT COALESCE(ds.total_voters, 0), COALESCE(ds.voted_count, 0)
    INTO v_total, v_voted
    FROM public.voter_dashboard_stats ds
    WHERE ds.tenant_id = p_tenant_id;
  ELSE
    SELECT
      pg_catalog.count(*)::bigint,
      pg_catalog.count(CASE WHEN v.has_voted IS TRUE OR v.favor_status = 'voted' THEN 1 END)::bigint
    INTO v_total, v_voted
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.part_no = v_part;
  END IF;

  v_total := COALESCE(v_total, 0);
  v_voted := COALESCE(v_voted, 0);
  v_pending := GREATEST(v_total - v_voted, 0);

  RETURN pg_catalog.jsonb_build_object(
    'tenant_id', p_tenant_id,
    'part_no', v_part,
    'total_voters', v_total,
    'voted_count', v_voted,
    'pending_count', v_pending,
    'completion_pct', CASE WHEN v_total > 0 THEN pg_catalog.round((v_voted::numeric * 100.0) / v_total, 1) ELSE 0 END
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_first_name_counts(
  p_tenant_id UUID,
  p_search    TEXT DEFAULT '',
  p_limit     INTEGER DEFAULT 100
)
RETURNS TABLE (
  first_name  TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  WITH names AS (
    SELECT
      COALESCE(
        NULLIF(pg_catalog.btrim(v.applicant_first_name), ''),
        NULLIF(pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' ', 1), '')
      ) AS fn
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
  )
  SELECT n.fn AS first_name, pg_catalog.count(*)::bigint AS voter_count
  FROM names n
  WHERE n.fn IS NOT NULL
    AND n.fn <> ''
    AND (
      COALESCE(pg_catalog.btrim(p_search), '') = ''
      OR n.fn ILIKE '%' || pg_catalog.btrim(p_search) || '%'
    )
  GROUP BY n.fn
  ORDER BY voter_count DESC, n.fn ASC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 100), 1), 250);
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_favour_counts(
  p_tenant_id UUID,
  p_part_no   TEXT DEFAULT 'ALL'
)
RETURNS TABLE (
  favor_status TEXT,
  voter_count  BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT
    COALESCE(NULLIF(pg_catalog.btrim(v.favor_status), ''), 'Unassigned') AS favor_status,
    pg_catalog.count(*)::bigint AS voter_count
  FROM public.voters v
  WHERE v.tenant_id = p_tenant_id
    AND (
      COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL') IN ('ALL', 'all')
      OR v.part_no = pg_catalog.btrim(p_part_no)
    )
  GROUP BY 1
  ORDER BY voter_count DESC, favor_status ASC;
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_family_voting_groups(
  p_tenant_id UUID,
  p_part_no   TEXT DEFAULT 'ALL',
  p_search    TEXT DEFAULT '',
  p_offset    INTEGER DEFAULT 0,
  p_limit     INTEGER DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_part   TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_search TEXT := pg_catalog.btrim(COALESCE(p_search, ''));
  v_limit  INTEGER := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 60);
  v_offset INTEGER := GREATEST(COALESCE(p_offset, 0), 0);
  v_groups JSONB;
BEGIN
  WITH eligible AS (
    SELECT
      v.id,
      COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') AS p_no,
      pg_catalog.btrim(v.house_number) AS hn,
      v.slnoinpart,
      v.epic_number,
      v.applicant_full_name,
      v.applicant_full_name_l1,
      v.age,
      v.gender,
      v.v_address,
      v.v_address_l1,
      v.mobile_number,
      v.favor_status,
      (v.has_voted IS TRUE OR v.favor_status = 'voted') AS is_voted
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.is_dead IS NOT TRUE
      AND COALESCE(pg_catalog.btrim(v.house_number), '') <> ''
      AND pg_catalog.lower(pg_catalog.btrim(v.house_number)) NOT IN ('0', 'na', 'n/a', 'nil', 'none', 'others')
      AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
  ),
  families AS (
    SELECT
      e.p_no AS part_no,
      e.hn   AS house_number,
      pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(e.v_address), ''), e.v_address_l1, '')) AS address,
      pg_catalog.count(*)::bigint AS total_members,
      pg_catalog.count(CASE WHEN e.is_voted THEN 1 END)::bigint AS voted_members,
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'id', e.id,
          'slnoinpart', e.slnoinpart,
          'epic_number', e.epic_number,
          'applicant_full_name', e.applicant_full_name,
          'applicant_full_name_l1', e.applicant_full_name_l1,
          'age', e.age,
          'gender', e.gender,
          'part_no', e.p_no,
          'house_number', e.hn,
          'v_address', e.v_address,
          'v_address_l1', e.v_address_l1,
          'mobile_number', e.mobile_number,
          'favor_status', e.favor_status,
          'has_voted', e.is_voted
        )
        ORDER BY e.slnoinpart ASC NULLS LAST, e.id ASC
      ) AS members
    FROM eligible e
    GROUP BY e.p_no, e.hn
    HAVING pg_catalog.count(*) >= 2
      AND (
        v_search = ''
        OR e.hn ILIKE '%' || v_search || '%'
        OR pg_catalog.bool_or(
          COALESCE(e.applicant_full_name, '') ILIKE '%' || v_search || '%'
          OR COALESCE(e.applicant_full_name_l1, '') ILIKE '%' || v_search || '%'
          OR COALESCE(e.epic_number, '') ILIKE '%' || v_search || '%'
        )
      )
    ORDER BY total_members DESC, e.p_no ASC, e.hn ASC
    OFFSET v_offset
    LIMIT v_limit
  )
  SELECT COALESCE(
    pg_catalog.jsonb_agg(
      pg_catalog.jsonb_build_object(
        'group_key', f.part_no || '::' || f.house_number,
        'part_no', f.part_no,
        'house_number', f.house_number,
        'address', f.address,
        'total_members', f.total_members,
        'voted_members', f.voted_members,
        'members', f.members
      )
    ),
    '[]'::jsonb
  )
  INTO v_groups
  FROM families f;

  RETURN pg_catalog.jsonb_build_object(
    'groups', v_groups,
    'count', pg_catalog.jsonb_array_length(v_groups)
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 3. Batch Polling & Batch Allocation RPCs (SECURITY DEFINER, search_path='')
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.bulk_mark_voters_voted(
  p_tenant_id UUID,
  p_voter_ids UUID[],
  p_has_voted BOOLEAN DEFAULT true
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_old         public.voters%ROWTYPE;
  v_new         public.voters%ROWTYPE;
  v_updated     BIGINT := 0;
  v_target      BOOLEAN := COALESCE(p_has_voted, true);
  v_next_favor  TEXT;
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  IF p_voter_ids IS NULL OR pg_catalog.array_length(p_voter_ids, 1) IS NULL THEN
    RETURN pg_catalog.jsonb_build_object('updated_count', 0);
  END IF;
  IF pg_catalog.array_length(p_voter_ids, 1) > 1000 THEN
    RAISE EXCEPTION 'Batch size exceeds maximum of 1000 voters' USING ERRCODE = '22023';
  END IF;

  SET LOCAL lock_timeout = '5000ms';
  SET LOCAL statement_timeout = '30000ms';

  -- Lock 1 (SHARED only — voting status does not touch group summaries or version)
  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));

  FOR v_old IN
    SELECT v.*
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.id = ANY(p_voter_ids)
    ORDER BY v.id ASC
    FOR UPDATE
  LOOP
    IF v_target THEN
      v_next_favor := 'voted';
    ELSE
      v_next_favor := CASE WHEN v_old.favor_status = 'voted' THEN NULL ELSE v_old.favor_status END;
    END IF;

    IF (v_old.has_voted IS NOT DISTINCT FROM v_target)
       AND (v_old.favor_status IS NOT DISTINCT FROM v_next_favor) THEN
      CONTINUE;
    END IF;

    UPDATE public.voters v
    SET has_voted    = v_target,
        favor_status = v_next_favor,
        updated_at   = pg_catalog.now()
    WHERE v.tenant_id = p_tenant_id
      AND v.id = v_old.id
    RETURNING * INTO v_new;

    PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_new, 0);
    v_updated := v_updated + 1;
  END LOOP;

  RETURN pg_catalog.jsonb_build_object('updated_count', v_updated);
END;
$$;

CREATE OR REPLACE FUNCTION public.bulk_allocate_voter_field(
  p_tenant_id   UUID,
  p_field       TEXT,
  p_value       TEXT,
  p_voter_ids   UUID[] DEFAULT NULL,
  p_last_names  TEXT[] DEFAULT NULL,
  p_first_names TEXT[] DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_field      TEXT := pg_catalog.lower(pg_catalog.btrim(COALESCE(p_field, '')));
  v_val        TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_value, '')), '');
  v_old        public.voters%ROWTYPE;
  v_new        public.voters%ROWTYPE;
  v_target_ids UUID[];
  v_updated    BIGINT := 0;
  v_new_ver    BIGINT := NULL;
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  IF v_field NOT IN ('caste', 'education', 'profession', 'favor_status') THEN
    RAISE EXCEPTION 'Invalid allocation field: %', p_field USING ERRCODE = '22023';
  END IF;
  IF v_val IS NULL THEN
    RAISE EXCEPTION 'Allocation value is required' USING ERRCODE = '22023';
  END IF;

  SET LOCAL lock_timeout = '5000ms';
  SET LOCAL statement_timeout = '60000ms';

  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  IF v_field <> 'favor_status' THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));
  END IF;

  SELECT COALESCE(pg_catalog.array_agg(v.id ORDER BY v.id ASC), ARRAY[]::UUID[])
  INTO v_target_ids
  FROM public.voters v
  WHERE v.tenant_id = p_tenant_id
    AND (
      (p_voter_ids IS NOT NULL AND pg_catalog.array_length(p_voter_ids, 1) IS NOT NULL AND v.id = ANY(p_voter_ids))
      OR (p_last_names IS NOT NULL AND pg_catalog.array_length(p_last_names, 1) IS NOT NULL AND (
            COALESCE(pg_catalog.btrim(v.applicant_last_name), '') = ANY(p_last_names)
            OR COALESCE(pg_catalog.btrim(v.applicant_last_name_l1), '') = ANY(p_last_names)
          ))
      OR (p_first_names IS NOT NULL AND pg_catalog.array_length(p_first_names, 1) IS NOT NULL AND (
            COALESCE(
              NULLIF(pg_catalog.btrim(v.applicant_first_name), ''),
              pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' ', 1)
            ) = ANY(p_first_names)
            OR COALESCE(pg_catalog.btrim(v.applicant_first_name_l1), '') = ANY(p_first_names)
          ))
    );

  IF pg_catalog.array_length(v_target_ids, 1) IS NULL THEN
    RETURN pg_catalog.jsonb_build_object('updated_count', 0, 'summary_version', v_new_ver);
  END IF;
  IF pg_catalog.array_length(v_target_ids, 1) > 5000 THEN
    RAISE EXCEPTION 'Selection exceeds single-batch cap of 5000 voters' USING ERRCODE = '22023';
  END IF;

  FOR v_old IN
    SELECT v.*
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.id = ANY(v_target_ids)
    ORDER BY v.id ASC
    FOR UPDATE
  LOOP
    IF (v_field = 'caste' AND v_old.caste IS NOT DISTINCT FROM v_val)
       OR (v_field = 'education' AND v_old.education IS NOT DISTINCT FROM v_val)
       OR (v_field = 'profession' AND v_old.profession IS NOT DISTINCT FROM v_val)
       OR (v_field = 'favor_status' AND v_old.favor_status IS NOT DISTINCT FROM v_val) THEN
      CONTINUE;
    END IF;

    UPDATE public.voters v
    SET caste        = CASE WHEN v_field = 'caste' THEN v_val ELSE v.caste END,
        education    = CASE WHEN v_field = 'education' THEN v_val ELSE v.education END,
        profession   = CASE WHEN v_field = 'profession' THEN v_val ELSE v.profession END,
        favor_status = CASE WHEN v_field = 'favor_status' THEN v_val ELSE v.favor_status END,
        has_voted    = CASE WHEN v_field = 'favor_status' AND v_val = 'voted' THEN true ELSE v.has_voted END,
        updated_at   = pg_catalog.now()
    WHERE v.tenant_id = p_tenant_id
      AND v.id = v_old.id
    RETURNING * INTO v_new;

    IF v_field <> 'favor_status' THEN
      PERFORM public._apply_voter_summary_deltas(p_tenant_id, v_old, v_new);
    END IF;
    PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_new, 0);
    v_updated := v_updated + 1;
  END LOOP;

  IF v_updated > 0 AND v_field <> 'favor_status' THEN
    v_new_ver := public._bump_tenant_summary_version(p_tenant_id);
  END IF;

  RETURN pg_catalog.jsonb_build_object('updated_count', v_updated, 'summary_version', v_new_ver);
END;
$$;

-- ----------------------------------------------------------------------------
-- 4. Explicit Function Privileges (authenticated ONLY; ZERO anon/PUBLIC/service_role)
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.get_tenant_booth_voting_stats(UUID, TEXT) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_first_name_counts(UUID, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_favour_counts(UUID, TEXT) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, INTEGER, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.bulk_mark_voters_voted(UUID, UUID[], BOOLEAN) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.bulk_allocate_voter_field(UUID, TEXT, TEXT, UUID[], TEXT[], TEXT[]) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.get_tenant_booth_voting_stats(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_first_name_counts(UUID, TEXT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_favour_counts(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.bulk_mark_voters_voted(UUID, UUID[], BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.bulk_allocate_voter_field(UUID, TEXT, TEXT, UUID[], TEXT[], TEXT[]) TO authenticated;

NOTIFY pgrst, 'reload schema';
