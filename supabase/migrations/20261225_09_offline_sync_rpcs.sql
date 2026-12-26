-- ============================================================================
-- Migration: 20261225_09_offline_sync_rpcs.sql
-- Purpose:
--   Add fast keyset-paginated snapshot & incremental delta sync RPCs so
--   mobile/desktop clients can download the voter roll once for local SQLite
--   queries and synchronize only edits (`updated_at`) with the server.
-- ============================================================================

-- Index for fast incremental delta pulls (`WHERE tenant_id = ... AND updated_at >= ...`)
CREATE INDEX IF NOT EXISTS idx_voters_tenant_updated_id
  ON public.voters (tenant_id, updated_at, id);

-- 1. Snapshot metadata for progress UI & freshness checks
CREATE OR REPLACE FUNCTION public.get_tenant_offline_snapshot_meta(
  p_tenant_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_total      BIGINT := 0;
  v_version    BIGINT := 1;
  v_latest_upd TIMESTAMPTZ;
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SELECT
    COALESCE(d.total_voters, 0),
    COALESCE(v.summary_version, 1)
  INTO v_total, v_version
  FROM (SELECT 1) _
  LEFT JOIN public.voter_dashboard_stats d ON d.tenant_id = p_tenant_id
  LEFT JOIN public.tenant_version_state v  ON v.tenant_id = p_tenant_id;

  IF v_total = 0 THEN
    SELECT pg_catalog.count(*)::bigint INTO v_total
    FROM public.voters
    WHERE tenant_id = p_tenant_id;
  END IF;

  SELECT pg_catalog.max(updated_at) INTO v_latest_upd
  FROM public.voters
  WHERE tenant_id = p_tenant_id;

  RETURN pg_catalog.jsonb_build_object(
    'total_voters', v_total,
    'summary_version', v_version,
    'latest_updated_at', v_latest_upd,
    'server_now', pg_catalog.now()
  );
END;
$$;

-- 2. Keyset-paginated full-roll snapshot pull (zero OFFSET, ~2000 rows/chunk)
CREATE OR REPLACE FUNCTION public.pull_tenant_voters_snapshot_chunk(
  p_tenant_id UUID,
  p_after_id  UUID DEFAULT NULL,
  p_limit     INTEGER DEFAULT 2000
)
RETURNS JSONB
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_limit   INTEGER := LEAST(GREATEST(COALESCE(p_limit, 2000), 100), 3000);
  v_items   JSONB := '[]'::jsonb;
  v_last_id UUID;
  v_cnt     INTEGER := 0;
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL statement_timeout = '15000ms';

  WITH chunk AS (
    SELECT
      v.id,
      v.tenant_id,
      v.slnoinpart,
      v.epic_number,
      v.applicant_full_name,
      v.applicant_full_name_l1,
      v.applicant_first_name,
      v.applicant_first_name_l1,
      v.applicant_last_name,
      v.applicant_last_name_l1,
      v.relation_full_name,
      v.relation_full_name_l1,
      v.relation_type,
      v.house_number,
      v.age,
      v.gender,
      v.v_address,
      v.v_address_l1,
      v.booth_address,
      v.booth_address_l1,
      v.ac_no,
      v.part_no,
      v.mobile_number,
      v.party_worker,
      v.visited_by,
      v.caste,
      v.nagar,
      v.society,
      v.education,
      v.profession,
      v.survey_status,
      v.favor_status,
      v.party,
      v.has_voted,
      v.is_dead,
      v.is_special,
      v.birthday,
      v.updated_at
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND (p_after_id IS NULL OR v.id > p_after_id)
    ORDER BY v.id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(c) ORDER BY c.id ASC), '[]'::jsonb),
    (SELECT c2.id FROM chunk c2 ORDER BY c2.id DESC LIMIT 1),
    pg_catalog.count(*)::integer
  INTO v_items, v_last_id, v_cnt
  FROM chunk c;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_after_id', v_last_id,
    'has_more', (v_cnt >= v_limit),
    'server_now', pg_catalog.now()
  );
END;
$$;

-- 3. Incremental delta sync pull (returns only rows changed since p_since)
CREATE OR REPLACE FUNCTION public.pull_tenant_voters_delta(
  p_tenant_id UUID,
  p_since     TIMESTAMPTZ,
  p_after_id  UUID DEFAULT NULL,
  p_limit     INTEGER DEFAULT 1000
)
RETURNS JSONB
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_limit   INTEGER := LEAST(GREATEST(COALESCE(p_limit, 1000), 50), 2000);
  v_items   JSONB := '[]'::jsonb;
  v_last_ts TIMESTAMPTZ;
  v_last_id UUID;
  v_cnt     INTEGER := 0;
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL statement_timeout = '15000ms';

  WITH chunk AS (
    SELECT
      v.id,
      v.tenant_id,
      v.slnoinpart,
      v.epic_number,
      v.applicant_full_name,
      v.applicant_full_name_l1,
      v.applicant_first_name,
      v.applicant_first_name_l1,
      v.applicant_last_name,
      v.applicant_last_name_l1,
      v.relation_full_name,
      v.relation_full_name_l1,
      v.relation_type,
      v.house_number,
      v.age,
      v.gender,
      v.v_address,
      v.v_address_l1,
      v.booth_address,
      v.booth_address_l1,
      v.ac_no,
      v.part_no,
      v.mobile_number,
      v.party_worker,
      v.visited_by,
      v.caste,
      v.nagar,
      v.society,
      v.education,
      v.profession,
      v.survey_status,
      v.favor_status,
      v.party,
      v.has_voted,
      v.is_dead,
      v.is_special,
      v.birthday,
      v.updated_at
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND (
        v.updated_at > p_since
        OR (v.updated_at = p_since AND (p_after_id IS NULL OR v.id > p_after_id))
      )
    ORDER BY v.updated_at ASC, v.id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(c) ORDER BY c.updated_at ASC, c.id ASC), '[]'::jsonb),
    (SELECT c2.updated_at FROM chunk c2 ORDER BY c2.updated_at DESC, c2.id DESC LIMIT 1),
    (SELECT c2.id FROM chunk c2 ORDER BY c2.updated_at DESC, c2.id DESC LIMIT 1),
    pg_catalog.count(*)::integer
  INTO v_items, v_last_ts, v_last_id, v_cnt
  FROM chunk c;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_since', v_last_ts,
    'next_after_id', v_last_id,
    'has_more', (v_cnt >= v_limit),
    'server_now', pg_catalog.now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_tenant_offline_snapshot_meta(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.pull_tenant_voters_snapshot_chunk(UUID, UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.pull_tenant_voters_delta(UUID, TIMESTAMPTZ, UUID, INTEGER) TO authenticated;

NOTIFY pgrst, 'reload schema';

