-- ============================================================================
-- M5: Multi-Tenant Security Cutover — RLS, Helpers, Hardened RPCs & ACL Closure
-- CRITICAL: DO NOT EXECUTE UNTIL:
--   1) M1 (20261203_01) and M2+M3 (20261203_02) succeeded & verified 64,284 rows
--   2) M4 (scripts/bootstrap_default_tenant.mjs) created Auth SUPER_ADMIN & TENANT_ADMIN
--   3) Auth-enabled Flutter v2.0 client build is ready for synchronized cutover
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Drop temporary M2 compatibility triggers & unsafe legacy zero-arg RPCs
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_temp_voters_tenant ON public.voters;
DROP TRIGGER IF EXISTS trg_temp_summaries_tenant ON public.voter_group_summaries;
DROP TRIGGER IF EXISTS trg_temp_workers_tenant ON public.party_workers;
DROP TRIGGER IF EXISTS trg_temp_queries_tenant ON public.queries;
DROP FUNCTION IF EXISTS public.trg_temp_assign_default_tenant();

DROP FUNCTION IF EXISTS public.get_voter_statistics();
DROP FUNCTION IF EXISTS public.get_distinct_part_numbers();
DROP FUNCTION IF EXISTS public.get_part_no_counts();
DROP FUNCTION IF EXISTS public.get_address_counts();
DROP FUNCTION IF EXISTS public.get_caste_counts();
DROP FUNCTION IF EXISTS public.get_caste_with_counts();
DROP FUNCTION IF EXISTS public.get_education_counts();
DROP FUNCTION IF EXISTS public.get_family_counts();
DROP FUNCTION IF EXISTS public.get_favour_counts();
DROP FUNCTION IF EXISTS public.get_house_number_counts();
DROP FUNCTION IF EXISTS public.get_house_number_counts_by_ac(TEXT);
DROP FUNCTION IF EXISTS public.get_lastname_counts();
DROP FUNCTION IF EXISTS public.get_last_names_with_counts();
DROP FUNCTION IF EXISTS public.get_first_names_with_counts();
DROP FUNCTION IF EXISTS public.get_nagar_counts();
DROP FUNCTION IF EXISTS public.get_profession_counts();
DROP FUNCTION IF EXISTS public.get_society_counts();
DROP FUNCTION IF EXISTS public.get_duplicate_voters();
DROP FUNCTION IF EXISTS public.get_vote_completion_stats();
DROP FUNCTION IF EXISTS public.refresh_voter_group_summaries();

-- Harden existing timestamp trigger functions
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  NEW.updated_at = pg_catalog.now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_queries_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = '' AS $$
BEGIN
  NEW.updated_at = pg_catalog.now();
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Trusted Auth & RLS Predicate Helpers (Anti-Recursion, search_path='')
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.platform_admins pa
    WHERE pa.user_id = (SELECT auth.uid())
  );
$$;

CREATE OR REPLACE FUNCTION public.current_user_has_tenant_access(p_tenant_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p_tenant_id IS NOT NULL AND (
    public.is_super_admin()
    OR EXISTS (
      SELECT 1
      FROM public.tenant_memberships m
      JOIN public.tenants t ON t.id = m.tenant_id
      WHERE m.tenant_id = p_tenant_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
        AND t.status = 'active'
    )
  );
$$;

CREATE OR REPLACE FUNCTION public.has_tenant_role(p_tenant_id UUID, p_roles TEXT[])
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p_tenant_id IS NOT NULL AND (
    public.is_super_admin()
    OR EXISTS (
      SELECT 1
      FROM public.tenant_memberships m
      JOIN public.tenants t ON t.id = m.tenant_id
      WHERE m.tenant_id = p_tenant_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
        AND t.status = 'active'
        AND m.role = ANY(p_roles)
    )
  );
$$;

CREATE OR REPLACE FUNCTION public.admin_can_view_user_profile(p_target_user_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT p_target_user_id IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.tenant_memberships admin_m
    JOIN public.tenants t ON t.id = admin_m.tenant_id
    JOIN public.tenant_memberships target_m ON target_m.tenant_id = admin_m.tenant_id
    WHERE admin_m.user_id = (SELECT auth.uid())
      AND admin_m.role = 'TENANT_ADMIN'
      AND admin_m.status = 'active'
      AND t.status = 'active'
      AND target_m.user_id = p_target_user_id
  );
$$;

-- Optional masked member directory (excludes email & mobile_number)
CREATE OR REPLACE FUNCTION public.get_tenant_member_directory(p_tenant_id UUID)
RETURNS TABLE (
  user_id   UUID,
  full_name TEXT,
  role      TEXT,
  status    TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT m.user_id, COALESCE(up.full_name, ''), m.role, m.status
  FROM public.tenant_memberships m
  LEFT JOIN public.user_profiles up ON up.user_id = m.user_id
  WHERE m.tenant_id = p_tenant_id AND m.status IN ('active', 'invited')
  ORDER BY m.role ASC, up.full_name ASC;
END;
$$;

-- ----------------------------------------------------------------------------
-- 3. Security & Integrity Guard Triggers (Owner: postgres, search_path='')
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trg_guard_immutable_tenant_id()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.tenant_id IS DISTINCT FROM OLD.tenant_id THEN
    RAISE EXCEPTION 'tenant_id cannot be mutated' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_voters_tenant ON public.voters;
CREATE TRIGGER trg_guard_voters_tenant
  BEFORE UPDATE ON public.voters
  FOR EACH ROW EXECUTE FUNCTION public.trg_guard_immutable_tenant_id();

DROP TRIGGER IF EXISTS trg_guard_workers_tenant ON public.party_workers;
CREATE TRIGGER trg_guard_workers_tenant
  BEFORE UPDATE ON public.party_workers
  FOR EACH ROW EXECUTE FUNCTION public.trg_guard_immutable_tenant_id();

DROP TRIGGER IF EXISTS trg_guard_queries_tenant ON public.queries;
CREATE TRIGGER trg_guard_queries_tenant
  BEFORE UPDATE ON public.queries
  FOR EACH ROW EXECUTE FUNCTION public.trg_guard_immutable_tenant_id();

CREATE OR REPLACE FUNCTION public.trg_guard_membership_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_active_admins BIGINT;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.tenant_id IS DISTINCT FROM OLD.tenant_id OR NEW.user_id IS DISTINCT FROM OLD.user_id THEN
      RAISE EXCEPTION 'tenant_id and user_id cannot be changed' USING ERRCODE = '42501';
    END IF;
    -- Prevent self-elevation when caller is not platform super admin
    IF NEW.user_id = (SELECT auth.uid()) AND NOT public.is_super_admin() THEN
      IF NEW.role IS DISTINCT FROM OLD.role OR NEW.status IS DISTINCT FROM OLD.status THEN
        RAISE EXCEPTION 'Cannot modify own role or status' USING ERRCODE = '42501';
      END IF;
    END IF;
  END IF;

  IF TG_OP = 'DELETE' OR (TG_OP = 'UPDATE' AND (NEW.role <> 'TENANT_ADMIN' OR NEW.status <> 'active')) THEN
    IF OLD.role = 'TENANT_ADMIN' AND OLD.status = 'active' THEN
      SELECT pg_catalog.count(*) INTO v_active_admins
      FROM public.tenant_memberships m
      WHERE m.tenant_id = OLD.tenant_id
        AND m.role = 'TENANT_ADMIN'
        AND m.status = 'active'
        AND m.id <> OLD.id;
      IF v_active_admins = 0 THEN
        RAISE EXCEPTION 'Cannot remove or demote last active TENANT_ADMIN' USING ERRCODE = '23514';
      END IF;
    END IF;
  END IF;

  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_memberships ON public.tenant_memberships;
CREATE TRIGGER trg_guard_memberships
  BEFORE UPDATE OR DELETE ON public.tenant_memberships
  FOR EACH ROW EXECUTE FUNCTION public.trg_guard_membership_changes();

CREATE OR REPLACE FUNCTION public.trg_sync_user_profile_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_auth_email TEXT;
BEGIN
  SELECT u.email INTO v_auth_email FROM auth.users u WHERE u.id = NEW.user_id;
  NEW.email := v_auth_email;
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_profile_email ON public.user_profiles;
CREATE TRIGGER trg_sync_profile_email
  BEFORE INSERT OR UPDATE ON public.user_profiles
  FOR EACH ROW EXECUTE FUNCTION public.trg_sync_user_profile_email();

-- ----------------------------------------------------------------------------
-- 4. Client Read RPCs (SECURITY INVOKER — RLS enforced under caller JWT)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_tenants()
RETURNS TABLE (
  tenant_id             UUID,
  name                  TEXT,
  slug                  TEXT,
  status                TEXT,
  role                  TEXT,
  default_language      TEXT,
  ward_title            TEXT,
  ward_boundary_geojson JSONB,
  feature_flags         JSONB,
  summary_version       BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT
    t.id AS tenant_id,
    t.name,
    t.slug,
    t.status,
    CASE WHEN public.is_super_admin() THEN 'SUPER_ADMIN'::text ELSE m.role END AS role,
    COALESCE(ts.default_language, 'mr') AS default_language,
    ts.ward_title,
    ts.ward_boundary_geojson,
    COALESCE(ts.feature_flags, '{}'::jsonb) AS feature_flags,
    COALESCE(tv.summary_version, 1) AS summary_version
  FROM public.tenants t
  LEFT JOIN public.tenant_memberships m
    ON m.tenant_id = t.id AND m.user_id = (SELECT auth.uid()) AND m.status = 'active'
  LEFT JOIN public.tenant_settings ts ON ts.tenant_id = t.id
  LEFT JOIN public.tenant_version_state tv ON tv.tenant_id = t.id
  WHERE t.status = 'active'
    AND (public.is_super_admin() OR m.id IS NOT NULL)
  ORDER BY t.created_at ASC, t.name ASC;
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_dashboard_stats(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT COALESCE(
    (
      SELECT pg_catalog.jsonb_build_object(
        'tenant_id', ds.tenant_id,
        'total_voters', ds.total_voters,
        'voted_count', ds.voted_count,
        'special_count', ds.special_count,
        'duplicate_group_count', ds.duplicate_group_count,
        'summary_version', COALESCE(tv.summary_version, 1),
        'stats', ds.stats,
        'updated_at', ds.updated_at
      )
      FROM public.voter_dashboard_stats ds
      LEFT JOIN public.tenant_version_state tv ON tv.tenant_id = ds.tenant_id
      WHERE ds.tenant_id = p_tenant_id
    ),
    pg_catalog.jsonb_build_object(
      'tenant_id', p_tenant_id,
      'total_voters', 0,
      'voted_count', 0,
      'special_count', 0,
      'duplicate_group_count', 0,
      'summary_version', 1,
      'stats', '{}'::jsonb
    )
  );
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_part_numbers(p_tenant_id UUID)
RETURNS TABLE (part_no TEXT)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT s.item_key AS part_no
  FROM public.voter_group_summaries s
  WHERE s.tenant_id = p_tenant_id
    AND s.group_type = 'part_no'
    AND s.part_no = 'ALL'
    AND s.item_key <> 'Others'
  ORDER BY NULLIF(pg_catalog.regexp_replace(s.item_key, '\D', '', 'g'), '')::INTEGER NULLS LAST, s.item_key;
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_group_summaries_cursor(
  p_tenant_id     UUID,
  p_group_type    TEXT,
  p_part_no       TEXT DEFAULT 'ALL',
  p_search        TEXT DEFAULT '',
  p_cursor_count  BIGINT DEFAULT NULL,
  p_cursor_id     BIGINT DEFAULT NULL,
  p_limit         INTEGER DEFAULT 50
)
RETURNS TABLE (
  id            BIGINT,
  item_key      TEXT,
  item_label    TEXT,
  item_label_en TEXT,
  voter_count   BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT s.id, s.item_key, s.item_label, s.item_label_en, s.voter_count
  FROM public.voter_group_summaries s
  WHERE s.tenant_id = p_tenant_id
    AND s.group_type = p_group_type
    AND s.part_no = COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL')
    AND (
      COALESCE(pg_catalog.btrim(p_search), '') = ''
      OR s.item_label ILIKE '%' || pg_catalog.btrim(p_search) || '%'
      OR COALESCE(s.item_label_en, '') ILIKE '%' || pg_catalog.btrim(p_search) || '%'
      OR s.item_key ILIKE '%' || pg_catalog.btrim(p_search) || '%'
    )
    AND (
      p_cursor_count IS NULL
      OR s.voter_count < p_cursor_count
      OR (s.voter_count = p_cursor_count AND s.id > p_cursor_id)
    )
  ORDER BY s.voter_count DESC, s.id ASC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100);
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_duplicate_groups_cursor(
  p_tenant_id                UUID,
  p_expected_summary_version BIGINT DEFAULT NULL,
  p_cursor_count             BIGINT DEFAULT NULL,
  p_cursor_id                BIGINT DEFAULT NULL,
  p_limit                    INTEGER DEFAULT 25
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_cur_ver BIGINT;
  v_groups  JSONB;
  v_last_c  BIGINT;
  v_last_id BIGINT;
BEGIN
  SELECT tv.summary_version INTO v_cur_ver
  FROM public.tenant_version_state tv
  WHERE tv.tenant_id = p_tenant_id;

  v_cur_ver := COALESCE(v_cur_ver, 1);

  IF p_expected_summary_version IS NOT NULL AND v_cur_ver <> p_expected_summary_version THEN
    RETURN pg_catalog.jsonb_build_object(
      'status', 'CURSOR_STALE_SUMMARY_VERSION',
      'summary_version', v_cur_ver,
      'groups', '[]'::jsonb
    );
  END IF;

  WITH page_groups AS (
    SELECT g.*
    FROM public.voter_duplicate_groups g
    WHERE g.tenant_id = p_tenant_id
      AND (
        p_cursor_count IS NULL
        OR g.voter_count < p_cursor_count
        OR (g.voter_count = p_cursor_count AND g.id > p_cursor_id)
      )
    ORDER BY g.voter_count DESC, g.id ASC
    LIMIT LEAST(GREATEST(COALESCE(p_limit, 25), 1), 50)
  ),
  with_members AS (
    SELECT
      pg.*,
      (
        SELECT pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'id', v.id,
            'slnoinpart', v.slnoinpart,
            'epic_number', v.epic_number,
            'applicant_full_name', v.applicant_full_name,
            'applicant_full_name_l1', v.applicant_full_name_l1,
            'relation_full_name', v.relation_full_name,
            'relation_full_name_l1', v.relation_full_name_l1,
            'age', v.age,
            'gender', v.gender,
            'house_number', v.house_number,
            'v_address', v.v_address,
            'v_address_l1', v.v_address_l1,
            'part_no', v.part_no,
            'has_voted', v.has_voted,
            'favor_status', v.favor_status,
            'is_special', v.is_special,
            'mobile_number', v.mobile_number
          )
          ORDER BY v.part_no ASC NULLS LAST, v.slnoinpart ASC NULLS LAST, v.id ASC
        )
        FROM public.voter_duplicate_group_members m
        JOIN public.voters v ON v.tenant_id = m.tenant_id AND v.id = m.voter_id
        WHERE m.tenant_id = pg.tenant_id AND m.group_id = pg.id
      ) AS members
    FROM page_groups pg
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(
      pg_catalog.jsonb_build_object(
        'id', wm.id,
        'duplicate_key', wm.duplicate_key,
        'display_name_mr', wm.display_name_mr,
        'display_name_en', wm.display_name_en,
        'display_relation_mr', wm.display_relation_mr,
        'display_relation_en', wm.display_relation_en,
        'gender', wm.gender,
        'age_min', wm.age_min,
        'age_max', wm.age_max,
        'confidence', wm.confidence,
        'voter_count', wm.voter_count,
        'members', COALESCE(wm.members, '[]'::jsonb)
      )
      ORDER BY wm.voter_count DESC, wm.id ASC
    ), '[]'::jsonb),
    pg_catalog.min(wm.voter_count) FILTER (WHERE wm.id = (SELECT pg2.id FROM page_groups pg2 ORDER BY pg2.voter_count DESC, pg2.id ASC OFFSET (SELECT GREATEST(pg_catalog.count(*) - 1, 0) FROM page_groups) LIMIT 1)),
    (SELECT pg2.id FROM page_groups pg2 ORDER BY pg2.voter_count DESC, pg2.id ASC OFFSET (SELECT GREATEST(pg_catalog.count(*) - 1, 0) FROM page_groups) LIMIT 1)
  INTO v_groups, v_last_c, v_last_id
  FROM with_members wm;

  RETURN pg_catalog.jsonb_build_object(
    'status', 'OK',
    'summary_version', v_cur_ver,
    'next_cursor_count', v_last_c,
    'next_cursor_id', v_last_id,
    'groups', v_groups
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_vote_completion_stats(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT pg_catalog.jsonb_build_object(
    'total', COALESCE(ds.total_voters, 0),
    'voted', COALESCE(ds.voted_count, 0),
    'special', COALESCE(ds.special_count, 0),
    'duplicate_groups', COALESCE(ds.duplicate_group_count, 0)
  )
  FROM public.voter_dashboard_stats ds
  WHERE ds.tenant_id = p_tenant_id;
$$;

-- ----------------------------------------------------------------------------
-- 5. Client Write RPCs (Auth Line 1 -> Lock 1 -> Lock 2 -> DML -> Deltas -> Version)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.mark_voter_poll_status(
  p_tenant_id     UUID,
  p_voter_id      UUID,
  p_has_voted     BOOLEAN DEFAULT NULL,
  p_favor_status  TEXT DEFAULT NULL,
  p_survey_status TEXT DEFAULT NULL,
  p_mobile_number TEXT DEFAULT NULL,
  p_is_special    BOOLEAN DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_old public.voters%ROWTYPE;
  v_new public.voters%ROWTYPE;
BEGIN
  -- 1. Authorize BEFORE locking
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL lock_timeout = '3000ms';
  SET LOCAL statement_timeout = '15000ms';

  -- 2. Lock 1 (SHARED only — polling does NOT acquire Lock 2 or bump summary_version!)
  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));

  SELECT * INTO v_old FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object('updated', false);
  END IF;

  UPDATE public.voters v
  SET has_voted     = COALESCE(p_has_voted, v.has_voted),
      favor_status  = COALESCE(p_favor_status, v.favor_status),
      survey_status = COALESCE(p_survey_status, v.survey_status),
      mobile_number = COALESCE(p_mobile_number, v.mobile_number),
      is_special    = COALESCE(p_is_special, v.is_special),
      updated_at    = pg_catalog.now()
  WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id
  RETURNING * INTO v_new;

  PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_new, 0);

  RETURN pg_catalog.jsonb_build_object('updated', true, 'id', v_new.id, 'updated_at', v_new.updated_at);
END;
$$;

CREATE OR REPLACE FUNCTION public.insert_tenant_voter(
  p_tenant_id UUID,
  p_payload   JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_id          UUID := COALESCE(NULLIF(p_payload->>'id', '')::uuid, pg_catalog.gen_random_uuid());
  v_new         public.voters%ROWTYPE;
  v_empty       public.voters%ROWTYPE;
  v_dup_delta   BIGINT := 0;
  v_new_ver     BIGINT;
  v_new_name    TEXT;
  v_new_gender  TEXT;
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['MANAGER', 'TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL lock_timeout = '3000ms';
  SET LOCAL statement_timeout = '15000ms';

  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  INSERT INTO public.voters (
    id, tenant_id, slnoinpart, epic_number,
    applicant_full_name, applicant_full_name_l1,
    applicant_first_name, applicant_first_name_l1,
    applicant_last_name, applicant_last_name_l1,
    relation_full_name, relation_full_name_l1, relation_type,
    house_number, age, gender,
    v_address, v_address_l1, booth_address, booth_address_l1,
    part_no, ac_no, mobile_number, caste, nagar, society,
    education, profession, party, favor_status, survey_status,
    has_voted, is_special, is_dead
  ) VALUES (
    v_id, p_tenant_id,
    NULLIF(p_payload->>'slnoinpart', '')::integer,
    NULLIF(p_payload->>'epic_number', ''),
    NULLIF(p_payload->>'applicant_full_name', ''),
    NULLIF(p_payload->>'applicant_full_name_l1', ''),
    NULLIF(p_payload->>'applicant_first_name', ''),
    NULLIF(p_payload->>'applicant_first_name_l1', ''),
    NULLIF(p_payload->>'applicant_last_name', ''),
    NULLIF(p_payload->>'applicant_last_name_l1', ''),
    NULLIF(p_payload->>'relation_full_name', ''),
    NULLIF(p_payload->>'relation_full_name_l1', ''),
    NULLIF(p_payload->>'relation_type', ''),
    NULLIF(p_payload->>'house_number', ''),
    NULLIF(p_payload->>'age', '')::integer,
    NULLIF(p_payload->>'gender', ''),
    NULLIF(p_payload->>'v_address', ''),
    NULLIF(p_payload->>'v_address_l1', ''),
    NULLIF(p_payload->>'booth_address', ''),
    NULLIF(p_payload->>'booth_address_l1', ''),
    NULLIF(p_payload->>'part_no', ''),
    NULLIF(p_payload->>'ac_no', ''),
    NULLIF(p_payload->>'mobile_number', ''),
    NULLIF(p_payload->>'caste', ''),
    NULLIF(p_payload->>'nagar', ''),
    NULLIF(p_payload->>'society', ''),
    NULLIF(p_payload->>'education', ''),
    NULLIF(p_payload->>'profession', ''),
    NULLIF(p_payload->>'party', ''),
    NULLIF(p_payload->>'favor_status', ''),
    COALESCE(NULLIF(p_payload->>'survey_status', ''), 'pending'),
    COALESCE((p_payload->>'has_voted')::boolean, false),
    COALESCE((p_payload->>'is_special')::boolean, false),
    COALESCE((p_payload->>'is_dead')::boolean, false)
  )
  ON CONFLICT (tenant_id, id) DO NOTHING
  RETURNING * INTO v_new;

  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object('inserted', false, 'id', v_id);
  END IF;

  v_new_name := public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v_new.applicant_full_name), ''), v_new.applicant_full_name_l1, ''));
  v_new_gender := pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v_new.gender, '')), 1, 1) COLLATE "C");

  v_dup_delta := public._reconcile_voter_duplicate_state(p_tenant_id, v_new.id, '', '', v_new_name, v_new_gender);
  PERFORM public._apply_voter_summary_deltas(p_tenant_id, v_empty, v_new);
  PERFORM public._apply_dashboard_deltas(p_tenant_id, v_empty, v_new, v_dup_delta);
  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  RETURN pg_catalog.jsonb_build_object('inserted', true, 'id', v_new.id, 'summary_version', v_new_ver);
END;
$$;

CREATE OR REPLACE FUNCTION public.update_tenant_voter(
  p_tenant_id UUID,
  p_voter_id  UUID,
  p_payload   JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_is_manager  BOOLEAN;
  v_is_operator BOOLEAN;
  v_old         public.voters%ROWTYPE;
  v_new         public.voters%ROWTYPE;
  v_structural  BOOLEAN := false;
  v_dup_delta   BIGINT  := 0;
  v_new_ver     BIGINT  := NULL;
  v_old_name    TEXT;
  v_old_gender  TEXT;
  v_new_name    TEXT;
  v_new_gender  TEXT;
BEGIN
  v_is_manager  := public.has_tenant_role(p_tenant_id, ARRAY['MANAGER', 'TENANT_ADMIN']);
  v_is_operator := public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR']);
  IF NOT v_is_manager AND NOT v_is_operator THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  -- Restrict OPERATOR from modifying core electoral roll identity columns
  IF NOT v_is_manager AND (
    p_payload ?| ARRAY['slnoinpart','epic_number','applicant_full_name','applicant_full_name_l1',
                        'applicant_last_name','applicant_last_name_l1','relation_full_name','relation_full_name_l1',
                        'age','gender','part_no','house_number','v_address','v_address_l1']
  ) THEN
    RAISE EXCEPTION 'OPERATOR cannot modify electoral roll identity fields' USING ERRCODE = '42501';
  END IF;

  v_structural := (
    p_payload ?| ARRAY['applicant_full_name','applicant_full_name_l1','applicant_last_name','applicant_last_name_l1',
                       'relation_full_name','relation_full_name_l1','age','gender','is_dead',
                       'house_number','part_no','v_address','v_address_l1',
                       'caste','education','nagar','profession','society']
  );

  SET LOCAL lock_timeout = '3000ms';
  SET LOCAL statement_timeout = '15000ms';

  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  IF v_structural THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));
  END IF;

  SELECT * INTO v_old FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object('updated', false);
  END IF;

  UPDATE public.voters v
  SET slnoinpart              = CASE WHEN v_is_manager AND p_payload ? 'slnoinpart' THEN NULLIF(p_payload->>'slnoinpart','')::integer ELSE v.slnoinpart END,
      epic_number             = CASE WHEN v_is_manager AND p_payload ? 'epic_number' THEN NULLIF(p_payload->>'epic_number','') ELSE v.epic_number END,
      applicant_full_name     = CASE WHEN v_is_manager AND p_payload ? 'applicant_full_name' THEN NULLIF(p_payload->>'applicant_full_name','') ELSE v.applicant_full_name END,
      applicant_full_name_l1  = CASE WHEN v_is_manager AND p_payload ? 'applicant_full_name_l1' THEN NULLIF(p_payload->>'applicant_full_name_l1','') ELSE v.applicant_full_name_l1 END,
      applicant_last_name     = CASE WHEN v_is_manager AND p_payload ? 'applicant_last_name' THEN NULLIF(p_payload->>'applicant_last_name','') ELSE v.applicant_last_name END,
      applicant_last_name_l1  = CASE WHEN v_is_manager AND p_payload ? 'applicant_last_name_l1' THEN NULLIF(p_payload->>'applicant_last_name_l1','') ELSE v.applicant_last_name_l1 END,
      relation_full_name      = CASE WHEN v_is_manager AND p_payload ? 'relation_full_name' THEN NULLIF(p_payload->>'relation_full_name','') ELSE v.relation_full_name END,
      relation_full_name_l1   = CASE WHEN v_is_manager AND p_payload ? 'relation_full_name_l1' THEN NULLIF(p_payload->>'relation_full_name_l1','') ELSE v.relation_full_name_l1 END,
      age                     = CASE WHEN v_is_manager AND p_payload ? 'age' THEN NULLIF(p_payload->>'age','')::integer ELSE v.age END,
      gender                  = CASE WHEN v_is_manager AND p_payload ? 'gender' THEN NULLIF(p_payload->>'gender','') ELSE v.gender END,
      house_number            = CASE WHEN v_is_manager AND p_payload ? 'house_number' THEN NULLIF(p_payload->>'house_number','') ELSE v.house_number END,
      part_no                 = CASE WHEN v_is_manager AND p_payload ? 'part_no' THEN NULLIF(p_payload->>'part_no','') ELSE v.part_no END,
      v_address               = CASE WHEN v_is_manager AND p_payload ? 'v_address' THEN NULLIF(p_payload->>'v_address','') ELSE v.v_address END,
      v_address_l1            = CASE WHEN v_is_manager AND p_payload ? 'v_address_l1' THEN NULLIF(p_payload->>'v_address_l1','') ELSE v.v_address_l1 END,
      mobile_number           = CASE WHEN p_payload ? 'mobile_number' THEN NULLIF(p_payload->>'mobile_number','') ELSE v.mobile_number END,
      caste                   = CASE WHEN p_payload ? 'caste' THEN NULLIF(p_payload->>'caste','') ELSE v.caste END,
      nagar                   = CASE WHEN p_payload ? 'nagar' THEN NULLIF(p_payload->>'nagar','') ELSE v.nagar END,
      society                 = CASE WHEN p_payload ? 'society' THEN NULLIF(p_payload->>'society','') ELSE v.society END,
      education               = CASE WHEN p_payload ? 'education' THEN NULLIF(p_payload->>'education','') ELSE v.education END,
      profession              = CASE WHEN p_payload ? 'profession' THEN NULLIF(p_payload->>'profession','') ELSE v.profession END,
      party                   = CASE WHEN p_payload ? 'party' THEN NULLIF(p_payload->>'party','') ELSE v.party END,
      favor_status            = CASE WHEN p_payload ? 'favor_status' THEN NULLIF(p_payload->>'favor_status','') ELSE v.favor_status END,
      survey_status           = CASE WHEN p_payload ? 'survey_status' THEN NULLIF(p_payload->>'survey_status','') ELSE v.survey_status END,
      visited_by              = CASE WHEN p_payload ? 'visited_by' THEN NULLIF(p_payload->>'visited_by','') ELSE v.visited_by END,
      has_voted               = CASE WHEN p_payload ? 'has_voted' THEN COALESCE((p_payload->>'has_voted')::boolean, false) ELSE v.has_voted END,
      is_special              = CASE WHEN p_payload ? 'is_special' THEN COALESCE((p_payload->>'is_special')::boolean, false) ELSE v.is_special END,
      is_dead                 = CASE WHEN p_payload ? 'is_dead' THEN COALESCE((p_payload->>'is_dead')::boolean, false) ELSE v.is_dead END,
      updated_at              = pg_catalog.now()
  WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id
  RETURNING * INTO v_new;

  -- Check if ANY meaningful data column changed (no-op guard)
  IF (v_old.applicant_full_name, v_old.applicant_full_name_l1, v_old.applicant_last_name, v_old.applicant_last_name_l1,
      v_old.relation_full_name, v_old.relation_full_name_l1, v_old.age, v_old.gender, v_old.is_dead,
      v_old.house_number, v_old.part_no, v_old.v_address, v_old.v_address_l1,
      v_old.caste, v_old.education, v_old.nagar, v_old.profession, v_old.society,
      v_old.mobile_number, v_old.party, v_old.favor_status, v_old.survey_status, v_old.visited_by,
      v_old.has_voted, v_old.is_special, v_old.slnoinpart, v_old.epic_number)
     IS NOT DISTINCT FROM
     (v_new.applicant_full_name, v_new.applicant_full_name_l1, v_new.applicant_last_name, v_new.applicant_last_name_l1,
      v_new.relation_full_name, v_new.relation_full_name_l1, v_new.age, v_new.gender, v_new.is_dead,
      v_new.house_number, v_new.part_no, v_new.v_address, v_new.v_address_l1,
      v_new.caste, v_new.education, v_new.nagar, v_new.profession, v_new.society,
      v_new.mobile_number, v_new.party, v_new.favor_status, v_new.survey_status, v_new.visited_by,
      v_new.has_voted, v_new.is_special, v_new.slnoinpart, v_new.epic_number) THEN
    RETURN pg_catalog.jsonb_build_object('updated', false, 'noop', true);
  END IF;

  IF v_structural THEN
    IF (v_old.applicant_full_name, v_old.applicant_full_name_l1, v_old.relation_full_name, v_old.relation_full_name_l1,
        v_old.age, v_old.gender, v_old.is_dead, v_old.house_number)
       IS DISTINCT FROM
       (v_new.applicant_full_name, v_new.applicant_full_name_l1, v_new.relation_full_name, v_new.relation_full_name_l1,
        v_new.age, v_new.gender, v_new.is_dead, v_new.house_number) THEN
      v_old_name   := public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v_old.applicant_full_name), ''), v_old.applicant_full_name_l1, ''));
      v_old_gender := pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v_old.gender, '')), 1, 1) COLLATE "C");
      v_new_name   := public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v_new.applicant_full_name), ''), v_new.applicant_full_name_l1, ''));
      v_new_gender := pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v_new.gender, '')), 1, 1) COLLATE "C");
      v_dup_delta  := public._reconcile_voter_duplicate_state(p_tenant_id, p_voter_id, v_old_name, v_old_gender, v_new_name, v_new_gender);
    END IF;

    PERFORM public._apply_voter_summary_deltas(p_tenant_id, v_old, v_new);
    PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_new, v_dup_delta);
    v_new_ver := public._bump_tenant_summary_version(p_tenant_id);
  ELSE
    PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_new, 0);
  END IF;

  RETURN pg_catalog.jsonb_build_object('updated', true, 'id', v_new.id, 'summary_version', v_new_ver);
END;
$$;

CREATE OR REPLACE FUNCTION public.delete_tenant_voter(
  p_tenant_id UUID,
  p_voter_id  UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_old        public.voters%ROWTYPE;
  v_empty      public.voters%ROWTYPE;
  v_old_name   TEXT;
  v_old_gender TEXT;
  v_dup_delta  BIGINT := 0;
  v_new_ver    BIGINT;
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL lock_timeout = '3000ms';
  SET LOCAL statement_timeout = '15000ms';

  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  SELECT * INTO v_old FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object('deleted', false);
  END IF;

  v_old_name   := public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v_old.applicant_full_name), ''), v_old.applicant_full_name_l1, ''));
  v_old_gender := pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v_old.gender, '')), 1, 1) COLLATE "C");

  -- Delete voter first inside locked scope, then reconcile slice & deltas
  DELETE FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id;

  v_dup_delta := public._reconcile_voter_duplicate_state(p_tenant_id, p_voter_id, v_old_name, v_old_gender, '', '');
  PERFORM public._apply_voter_summary_deltas(p_tenant_id, v_old, v_empty);
  PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_empty, v_dup_delta);
  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  RETURN pg_catalog.jsonb_build_object('deleted', true, 'id', p_voter_id, 'summary_version', v_new_ver);
END;
$$;

CREATE OR REPLACE FUNCTION public.refresh_tenant_summaries(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL lock_timeout = '10000ms';
  SET LOCAL statement_timeout = '120000ms';

  RETURN public._refresh_tenant_summaries_core(p_tenant_id);
END;
$$;

-- ----------------------------------------------------------------------------
-- 6. Server-Only Admin RPCs (service_role ONLY — revokes direct table access)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_refresh_tenant_summaries(p_tenant_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant not found or suspended' USING ERRCODE = '42501';
  END IF;

  SET LOCAL lock_timeout = '10000ms';
  SET LOCAL statement_timeout = '120000ms';

  RETURN public._refresh_tenant_summaries_core(p_tenant_id);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_get_edge_auth_context(
  p_tenant_id     UUID,
  p_actor_user_id UUID
)
RETURNS TABLE (
  tenant_status  TEXT,
  member_role    TEXT,
  member_status  TEXT,
  is_super_admin BOOLEAN
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    t.status AS tenant_status,
    m.role   AS member_role,
    m.status AS member_status,
    EXISTS (SELECT 1 FROM public.platform_admins pa WHERE pa.user_id = p_actor_user_id) AS is_super_admin
  FROM public.tenants t
  LEFT JOIN public.tenant_memberships m
    ON m.tenant_id = t.id AND m.user_id = p_actor_user_id
  WHERE t.id = p_tenant_id;
$$;

CREATE OR REPLACE FUNCTION public.create_tenant_with_admin(
  p_name         TEXT,
  p_slug         TEXT,
  p_admin_uid    UUID,
  p_admin_name   TEXT,
  p_admin_mobile TEXT,
  p_language     TEXT DEFAULT 'mr'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_tid UUID;
BEGIN
  INSERT INTO public.tenants (name, slug, status)
  VALUES (pg_catalog.btrim(p_name), pg_catalog.lower(pg_catalog.btrim(p_slug)), 'active')
  RETURNING id INTO v_tid;

  INSERT INTO public.tenant_settings (tenant_id, default_language, ward_title)
  VALUES (v_tid, COALESCE(NULLIF(p_language, ''), 'mr'), pg_catalog.btrim(p_name));

  INSERT INTO public.tenant_version_state (tenant_id, summary_version)
  VALUES (v_tid, 1);

  INSERT INTO public.voter_dashboard_stats (tenant_id, stats)
  VALUES (v_tid, pg_catalog.jsonb_build_object(
    'total_voters', 0,
    'age_groups', pg_catalog.jsonb_build_object('18-25',0,'26-35',0,'36-45',0,'46-59',0,'60+',0),
    'gender_groups', pg_catalog.jsonb_build_object('Male',0,'Female',0)
  ));

  INSERT INTO public.user_profiles (user_id, full_name, mobile_number, last_active_tenant_id)
  VALUES (p_admin_uid, COALESCE(p_admin_name, ''), p_admin_mobile, v_tid)
  ON CONFLICT (user_id) DO UPDATE
    SET full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.user_profiles.full_name),
        mobile_number = COALESCE(EXCLUDED.mobile_number, public.user_profiles.mobile_number),
        last_active_tenant_id = COALESCE(public.user_profiles.last_active_tenant_id, v_tid);

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, status)
  VALUES (v_tid, p_admin_uid, 'TENANT_ADMIN', 'active');

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (v_tid, p_admin_uid, 'TENANT_CREATED', pg_catalog.jsonb_build_object('slug', p_slug));

  RETURN pg_catalog.jsonb_build_object('tenant_id', v_tid, 'slug', pg_catalog.lower(pg_catalog.btrim(p_slug)));
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_start_tenant_import(
  p_tenant_id     UUID,
  p_actor_user_id UUID DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_job_id UUID;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_import_jobs (tenant_id, status, started_by)
  VALUES (p_tenant_id, 'IMPORTING', p_actor_user_id)
  RETURNING id INTO v_job_id;

  RETURN v_job_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_bulk_stage_voters(
  p_job_id    UUID,
  p_tenant_id UUID,
  p_rows      JSONB
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_base_num BIGINT;
  v_added    BIGINT;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.tenant_import_jobs j
    WHERE j.id = p_job_id AND j.tenant_id = p_tenant_id AND j.status = 'IMPORTING'
  ) THEN
    RAISE EXCEPTION 'Import job not in IMPORTING state' USING ERRCODE = '22023';
  END IF;

  SELECT COALESCE(pg_catalog.max(s.row_num), 0) INTO v_base_num
  FROM public.voter_import_staging s WHERE s.job_id = p_job_id;

  INSERT INTO public.voter_import_staging (job_id, tenant_id, row_num, payload)
  SELECT p_job_id, p_tenant_id, v_base_num + ord, val
  FROM pg_catalog.jsonb_array_elements(p_rows) WITH ORDINALITY AS t(val, ord);
  GET DIAGNOSTICS v_added = ROW_COUNT;

  UPDATE public.tenant_import_jobs
  SET staged_row_count = staged_row_count + v_added,
      updated_at = pg_catalog.now()
  WHERE id = p_job_id;

  RETURN v_added;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_finalize_tenant_import(
  p_job_id    UUID,
  p_tenant_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_applied BIGINT := 0;
  v_res     JSONB;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.tenant_import_jobs j
    WHERE j.id = p_job_id AND j.tenant_id = p_tenant_id AND j.status = 'IMPORTING'
  ) THEN
    RAISE EXCEPTION 'Import job not in IMPORTING state' USING ERRCODE = '22023';
  END IF;

  SET LOCAL lock_timeout = '10000ms';
  SET LOCAL statement_timeout = '180000ms';

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  UPDATE public.tenant_import_jobs SET status = 'FINALIZING', updated_at = pg_catalog.now() WHERE id = p_job_id;

  INSERT INTO public.voters (
    tenant_id, epic_number, slnoinpart,
    applicant_full_name, applicant_full_name_l1,
    applicant_last_name, applicant_last_name_l1,
    relation_full_name, relation_full_name_l1, relation_type,
    house_number, age, gender,
    v_address, v_address_l1, booth_address, booth_address_l1,
    part_no, ac_no, mobile_number
  )
  SELECT
    p_tenant_id,
    NULLIF(s.payload->>'epic_number', ''),
    NULLIF(s.payload->>'slnoinpart', '')::integer,
    NULLIF(s.payload->>'applicant_full_name', ''),
    NULLIF(s.payload->>'applicant_full_name_l1', ''),
    NULLIF(s.payload->>'applicant_last_name', ''),
    NULLIF(s.payload->>'applicant_last_name_l1', ''),
    NULLIF(s.payload->>'relation_full_name', ''),
    NULLIF(s.payload->>'relation_full_name_l1', ''),
    NULLIF(s.payload->>'relation_type', ''),
    NULLIF(s.payload->>'house_number', ''),
    NULLIF(s.payload->>'age', '')::integer,
    NULLIF(s.payload->>'gender', ''),
    NULLIF(s.payload->>'v_address', ''),
    NULLIF(s.payload->>'v_address_l1', ''),
    NULLIF(s.payload->>'booth_address', ''),
    NULLIF(s.payload->>'booth_address_l1', ''),
    NULLIF(s.payload->>'part_no', ''),
    NULLIF(s.payload->>'ac_no', ''),
    NULLIF(s.payload->>'mobile_number', '')
  FROM public.voter_import_staging s
  WHERE s.job_id = p_job_id AND s.tenant_id = p_tenant_id
  ORDER BY s.row_num ASC
  ON CONFLICT (tenant_id, epic_number) DO UPDATE
    SET slnoinpart             = EXCLUDED.slnoinpart,
        applicant_full_name    = EXCLUDED.applicant_full_name,
        applicant_full_name_l1 = EXCLUDED.applicant_full_name_l1,
        applicant_last_name    = EXCLUDED.applicant_last_name,
        applicant_last_name_l1 = EXCLUDED.applicant_last_name_l1,
        relation_full_name     = EXCLUDED.relation_full_name,
        relation_full_name_l1  = EXCLUDED.relation_full_name_l1,
        house_number           = EXCLUDED.house_number,
        age                    = EXCLUDED.age,
        gender                 = EXCLUDED.gender,
        v_address              = EXCLUDED.v_address,
        v_address_l1           = EXCLUDED.v_address_l1,
        part_no                = EXCLUDED.part_no,
        updated_at             = pg_catalog.now();
  GET DIAGNOSTICS v_applied = ROW_COUNT;

  DELETE FROM public.voter_import_staging WHERE job_id = p_job_id;
  v_res := public._refresh_tenant_summaries_core(p_tenant_id);

  UPDATE public.tenant_import_jobs
  SET status = 'READY',
      applied_row_count = v_applied,
      updated_at = pg_catalog.now()
  WHERE id = p_job_id;

  RETURN pg_catalog.jsonb_build_object('job_id', p_job_id, 'status', 'READY', 'applied', v_applied, 'summary', v_res);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_cancel_tenant_import(
  p_job_id    UUID,
  p_tenant_id UUID,
  p_error     TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.voter_import_staging WHERE job_id = p_job_id AND tenant_id = p_tenant_id;
  UPDATE public.tenant_import_jobs
  SET status = CASE WHEN p_error IS NOT NULL THEN 'FAILED' ELSE 'CANCELLED' END,
      error_message = COALESCE(p_error, error_message),
      updated_at = pg_catalog.now()
  WHERE id = p_job_id AND tenant_id = p_tenant_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_update_tenant_status(
  p_tenant_id     UUID,
  p_status        TEXT,
  p_actor_user_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.tenants SET status = p_status, updated_at = pg_catalog.now() WHERE id = p_tenant_id;
  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (p_tenant_id, p_actor_user_id, 'TENANT_STATUS_CHANGED', pg_catalog.jsonb_build_object('status', p_status));
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_manage_membership(
  p_tenant_id     UUID,
  p_target_uid    UUID,
  p_role          TEXT,
  p_status        TEXT,
  p_actor_user_id UUID
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_mid UUID;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, status, invited_by)
  VALUES (p_tenant_id, p_target_uid, p_role, p_status, p_actor_user_id)
  ON CONFLICT (tenant_id, user_id) DO UPDATE
    SET role = EXCLUDED.role,
        status = EXCLUDED.status,
        updated_at = pg_catalog.now()
  RETURNING id INTO v_mid;

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (p_tenant_id, p_actor_user_id, 'MEMBERSHIP_UPSERTED',
          pg_catalog.jsonb_build_object('target_user_id', p_target_uid, 'role', p_role, 'status', p_status));

  RETURN v_mid;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_sync_user_profile(
  p_user_id   UUID,
  p_full_name TEXT,
  p_mobile    TEXT,
  p_tenant_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.user_profiles (user_id, full_name, mobile_number, last_active_tenant_id)
  VALUES (p_user_id, COALESCE(p_full_name, ''), p_mobile, p_tenant_id)
  ON CONFLICT (user_id) DO UPDATE
    SET full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.user_profiles.full_name),
        mobile_number = COALESCE(EXCLUDED.mobile_number, public.user_profiles.mobile_number),
        last_active_tenant_id = COALESCE(EXCLUDED.last_active_tenant_id, public.user_profiles.last_active_tenant_id);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_delete_tenant_voter(
  p_tenant_id     UUID,
  p_voter_id      UUID,
  p_actor_user_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_old        public.voters%ROWTYPE;
  v_empty      public.voters%ROWTYPE;
  v_old_name   TEXT;
  v_old_gender TEXT;
  v_dup_delta  BIGINT := 0;
  v_new_ver    BIGINT;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock_shared(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  SELECT * INTO v_old FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object('deleted', false);
  END IF;

  v_old_name   := public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v_old.applicant_full_name), ''), v_old.applicant_full_name_l1, ''));
  v_old_gender := pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v_old.gender, '')), 1, 1) COLLATE "C");

  DELETE FROM public.voters v WHERE v.tenant_id = p_tenant_id AND v.id = p_voter_id;
  v_dup_delta := public._reconcile_voter_duplicate_state(p_tenant_id, p_voter_id, v_old_name, v_old_gender, '', '');
  PERFORM public._apply_voter_summary_deltas(p_tenant_id, v_old, v_empty);
  PERFORM public._apply_dashboard_deltas(p_tenant_id, v_old, v_empty, v_dup_delta);
  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (p_tenant_id, p_actor_user_id, 'ADMIN_DELETE_VOTER', pg_catalog.jsonb_build_object('voter_id', p_voter_id));

  RETURN pg_catalog.jsonb_build_object('deleted', true, 'id', p_voter_id, 'summary_version', v_new_ver);
END;
$$;

-- ----------------------------------------------------------------------------
-- 7. Strict RLS Policies Across ALL Public Tables
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  v_tbl TEXT;
BEGIN
  FOR v_tbl IN
    SELECT t FROM pg_catalog.unnest(ARRAY[
      'tenants','tenant_settings','tenant_version_state','user_profiles','platform_admins',
      'tenant_memberships','tenant_audit_logs','_internal_rebuild_locks',
      'tenant_import_jobs','voter_import_staging','voters','voter_group_summaries',
      'voter_dashboard_stats','_bak_voter_dashboard_stats','voter_duplicate_groups','voter_duplicate_group_members',
      'party_workers','queries','admins'
    ]) AS t
  LOOP
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name=v_tbl) THEN
      EXECUTE pg_catalog.format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', v_tbl);
    END IF;
  END LOOP;
END $$;

-- Drop old open policies + target policies for idempotency
DROP POLICY IF EXISTS "Allow all operations on voters" ON public.voters;
DROP POLICY IF EXISTS "Allow all operations on admins" ON public.admins;
DROP POLICY IF EXISTS "Allow all operations on party_workers" ON public.party_workers;
DROP POLICY IF EXISTS "Allow all operations on queries" ON public.queries;
DROP POLICY IF EXISTS "Allow all voter_group_summaries" ON public.voter_group_summaries;
DROP POLICY IF EXISTS "Allow all voter_dashboard_stats" ON public.voter_dashboard_stats;

-- tenants
DROP POLICY IF EXISTS tenants_select ON public.tenants;
CREATE POLICY tenants_select ON public.tenants FOR SELECT TO authenticated
  USING (public.is_super_admin() OR public.current_user_has_tenant_access(id));
DROP POLICY IF EXISTS tenants_update ON public.tenants;
CREATE POLICY tenants_update ON public.tenants FOR UPDATE TO authenticated
  USING (public.is_super_admin() OR public.has_tenant_role(id, ARRAY['TENANT_ADMIN']))
  WITH CHECK (public.is_super_admin() OR public.has_tenant_role(id, ARRAY['TENANT_ADMIN']));

-- tenant_settings
DROP POLICY IF EXISTS tenant_settings_select ON public.tenant_settings;
CREATE POLICY tenant_settings_select ON public.tenant_settings FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS tenant_settings_update ON public.tenant_settings;
CREATE POLICY tenant_settings_update ON public.tenant_settings FOR UPDATE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']))
  WITH CHECK (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

-- tenant_version_state (SELECT only)
DROP POLICY IF EXISTS tenant_version_select ON public.tenant_version_state;
CREATE POLICY tenant_version_select ON public.tenant_version_state FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

-- platform_admins (own row SELECT only)
DROP POLICY IF EXISTS platform_admins_self ON public.platform_admins;
CREATE POLICY platform_admins_self ON public.platform_admins FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- user_profiles (strict 4-tier privacy)
DROP POLICY IF EXISTS user_profiles_select ON public.user_profiles;
CREATE POLICY user_profiles_select ON public.user_profiles FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR public.is_super_admin() OR public.admin_can_view_user_profile(user_id));
DROP POLICY IF EXISTS user_profiles_insert ON public.user_profiles;
CREATE POLICY user_profiles_insert ON public.user_profiles FOR INSERT TO authenticated
  WITH CHECK (
    user_id = (SELECT auth.uid())
    AND (last_active_tenant_id IS NULL OR public.current_user_has_tenant_access(last_active_tenant_id))
  );
DROP POLICY IF EXISTS user_profiles_update ON public.user_profiles;
CREATE POLICY user_profiles_update ON public.user_profiles FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (
    user_id = (SELECT auth.uid())
    AND (last_active_tenant_id IS NULL OR public.current_user_has_tenant_access(last_active_tenant_id))
  );

-- tenant_memberships
DROP POLICY IF EXISTS memberships_select ON public.tenant_memberships;
CREATE POLICY memberships_select ON public.tenant_memberships FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()) OR public.is_super_admin() OR public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN','MANAGER']));
DROP POLICY IF EXISTS memberships_insert ON public.tenant_memberships;
CREATE POLICY memberships_insert ON public.tenant_memberships FOR INSERT TO authenticated
  WITH CHECK (public.is_super_admin() OR public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));
DROP POLICY IF EXISTS memberships_update ON public.tenant_memberships;
CREATE POLICY memberships_update ON public.tenant_memberships FOR UPDATE TO authenticated
  USING (public.is_super_admin() OR public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']))
  WITH CHECK (public.is_super_admin() OR public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));
DROP POLICY IF EXISTS memberships_delete ON public.tenant_memberships;
CREATE POLICY memberships_delete ON public.tenant_memberships FOR DELETE TO authenticated
  USING (public.is_super_admin() OR public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

-- tenant_audit_logs (TENANT_ADMIN read only)
DROP POLICY IF EXISTS audit_logs_select ON public.tenant_audit_logs;
CREATE POLICY audit_logs_select ON public.tenant_audit_logs FOR SELECT TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

-- voters & derived tables (SELECT only; all writes via SECURITY DEFINER RPCs)
DROP POLICY IF EXISTS voters_select ON public.voters;
CREATE POLICY voters_select ON public.voters FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS summaries_select ON public.voter_group_summaries;
CREATE POLICY summaries_select ON public.voter_group_summaries FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS stats_select ON public.voter_dashboard_stats;
CREATE POLICY stats_select ON public.voter_dashboard_stats FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS dup_groups_select ON public.voter_duplicate_groups;
CREATE POLICY dup_groups_select ON public.voter_duplicate_groups FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS dup_members_select ON public.voter_duplicate_group_members;
CREATE POLICY dup_members_select ON public.voter_duplicate_group_members FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

-- party_workers
DROP POLICY IF EXISTS workers_select ON public.party_workers;
CREATE POLICY workers_select ON public.party_workers FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));
DROP POLICY IF EXISTS workers_insert ON public.party_workers;
CREATE POLICY workers_insert ON public.party_workers FOR INSERT TO authenticated
  WITH CHECK (public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']));
DROP POLICY IF EXISTS workers_update ON public.party_workers;
CREATE POLICY workers_update ON public.party_workers FOR UPDATE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']))
  WITH CHECK (public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']));
DROP POLICY IF EXISTS workers_delete ON public.party_workers;
CREATE POLICY workers_delete ON public.party_workers FOR DELETE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

-- queries
DROP POLICY IF EXISTS queries_select ON public.queries;
CREATE POLICY queries_select ON public.queries FOR SELECT TO authenticated
  USING ((user_id = (SELECT auth.uid()) AND public.current_user_has_tenant_access(tenant_id)) OR public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']));
DROP POLICY IF EXISTS queries_insert ON public.queries;
CREATE POLICY queries_insert ON public.queries FOR INSERT TO authenticated
  WITH CHECK (public.current_user_has_tenant_access(tenant_id) AND user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS queries_update ON public.queries;
CREATE POLICY queries_update ON public.queries FOR UPDATE TO authenticated
  USING ((user_id = (SELECT auth.uid()) AND status = 'Under Review' AND public.current_user_has_tenant_access(tenant_id)) OR public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']))
  WITH CHECK ((user_id = (SELECT auth.uid()) AND status = 'Under Review' AND public.current_user_has_tenant_access(tenant_id)) OR public.has_tenant_role(tenant_id, ARRAY['MANAGER','TENANT_ADMIN']));
DROP POLICY IF EXISTS queries_delete ON public.queries;
CREATE POLICY queries_delete ON public.queries FOR DELETE TO authenticated
  USING (public.has_tenant_role(tenant_id, ARRAY['TENANT_ADMIN']));

-- ----------------------------------------------------------------------------
-- 8. Explicit ACL Lockdown (PUBLIC, anon, authenticated, service_role)
-- ----------------------------------------------------------------------------
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA public TO authenticated, service_role;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated, service_role;

-- Minimal explicit grants for authenticated
GRANT SELECT (id, name, slug, status, created_at, updated_at) ON public.tenants TO authenticated;
GRANT UPDATE (name, slug) ON public.tenants TO authenticated;

GRANT SELECT (tenant_id, default_language, ward_title, ward_boundary_geojson, feature_flags, branding, updated_at) ON public.tenant_settings TO authenticated;
GRANT UPDATE (default_language, ward_title, ward_boundary_geojson, feature_flags, branding) ON public.tenant_settings TO authenticated;

GRANT SELECT (user_id, full_name, mobile_number, email, last_active_tenant_id, updated_at) ON public.user_profiles TO authenticated;
GRANT INSERT (user_id, full_name, mobile_number, last_active_tenant_id) ON public.user_profiles TO authenticated;
GRANT UPDATE (full_name, mobile_number, last_active_tenant_id) ON public.user_profiles TO authenticated;

GRANT SELECT (id, tenant_id, user_id, role, status, invited_by, created_at, updated_at) ON public.tenant_memberships TO authenticated;
GRANT INSERT (tenant_id, user_id, role, status, invited_by) ON public.tenant_memberships TO authenticated;
GRANT UPDATE (role, status) ON public.tenant_memberships TO authenticated;
GRANT DELETE ON public.tenant_memberships TO authenticated;

GRANT SELECT (user_id, granted_at) ON public.platform_admins TO authenticated;
GRANT SELECT ON public.tenant_version_state, public.tenant_audit_logs TO authenticated;
GRANT SELECT ON public.voters, public.voter_group_summaries, public.voter_dashboard_stats,
                public.voter_duplicate_groups, public.voter_duplicate_group_members TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.party_workers, public.queries TO authenticated;

-- Explicit function EXECUTE grants ONLY
GRANT EXECUTE ON FUNCTION public.norm_person_text(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_super_admin() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.current_user_has_tenant_access(UUID) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.has_tenant_role(UUID, TEXT[]) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_can_view_user_profile(UUID) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_member_directory(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_tenants() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_dashboard_stats(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_part_numbers(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_group_summaries_cursor(UUID, TEXT, TEXT, TEXT, BIGINT, BIGINT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_duplicate_groups_cursor(UUID, BIGINT, BIGINT, BIGINT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_vote_completion_stats(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_voter_poll_status(UUID, UUID, BOOLEAN, TEXT, TEXT, TEXT, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.insert_tenant_voter(UUID, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_tenant_voter(UUID, UUID, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.delete_tenant_voter(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.refresh_tenant_summaries(UUID) TO authenticated;

GRANT EXECUTE ON FUNCTION public.admin_refresh_tenant_summaries(UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_get_edge_auth_context(UUID, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_with_admin(TEXT, TEXT, UUID, TEXT, TEXT, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_start_tenant_import(UUID, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_bulk_stage_voters(UUID, UUID, JSONB) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_finalize_tenant_import(UUID, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_cancel_tenant_import(UUID, UUID, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_update_tenant_status(UUID, TEXT, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_manage_membership(UUID, UUID, TEXT, TEXT, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_sync_user_profile(UUID, TEXT, TEXT, UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_delete_tenant_voter(UUID, UUID, UUID) TO service_role;

-- Future defaults lockdown
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';
