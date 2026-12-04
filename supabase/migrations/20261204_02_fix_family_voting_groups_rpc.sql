-- ============================================================================
-- M7.2 Hotfix: Make `get_tenant_family_voting_groups` sub-10ms using precomputed
--              `voter_group_summaries` + partial index (fixes 57014 timeout)
-- Root Cause:
--   Putting `bool_or(applicant_full_name ILIKE ...)` in the same query as
--   `v_search = ''` prevented an Index-Only Scan and forced a 64,284-row
--   heap scan + aggregate on every call, hitting statement timeout (57014).
-- Fix:
--   1. Partial covering index `idx_summaries_tenant_family_house_fast` on
--      `public.voter_group_summaries` for `house_number` groups with >= 2 voters.
--   2. Separate `IF v_search = ''` branch reading top 30 families straight from
--      `public.voter_group_summaries` (~1 ms, ZERO scan of 64,284 voters), and
--      indexed `ELSE` search branch using trigram/summary lookups before
--      aggregating ONLY the 30 selected families via `idx_voters_tenant_family_house`.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_summaries_tenant_family_house_fast
  ON public.voter_group_summaries (tenant_id, voter_count DESC, part_no ASC, item_key ASC)
  WHERE group_type = 'house_number' AND part_no <> 'ALL' AND voter_count >= 2;

CREATE OR REPLACE FUNCTION public.get_tenant_family_voting_groups(
  p_tenant_id    UUID,
  p_part_no      TEXT DEFAULT 'ALL',
  p_search       TEXT DEFAULT '',
  p_cursor_total BIGINT DEFAULT NULL,
  p_cursor_part  TEXT DEFAULT NULL,
  p_cursor_house TEXT DEFAULT NULL,
  p_limit        INTEGER DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_part     TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_search   TEXT := pg_catalog.btrim(COALESCE(p_search, ''));
  v_limit    INTEGER := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 60);
  v_groups   JSONB;
  v_cnt      INTEGER;
  v_last_obj JSONB;
BEGIN
  IF v_search = '' THEN
    WITH family_keys AS MATERIALIZED (
      SELECT
        s.part_no AS part_no,
        s.item_key AS house_number,
        s.voter_count AS total_members
      FROM public.voter_group_summaries s
      WHERE s.tenant_id = p_tenant_id
        AND s.group_type = 'house_number'
        AND s.part_no <> 'ALL'
        AND s.voter_count >= 2
        AND (v_part IN ('ALL', 'all') OR s.part_no = v_part)
        AND pg_catalog.lower(s.item_key) NOT IN ('0', 'na', 'n/a', 'nil', 'none', 'others')
        AND (
          p_cursor_total IS NULL
          OR s.voter_count < p_cursor_total
          OR (
            s.voter_count = p_cursor_total
            AND (
              s.part_no > COALESCE(p_cursor_part, '')
              OR (s.part_no = COALESCE(p_cursor_part, '') AND s.item_key > COALESCE(p_cursor_house, ''))
            )
          )
        )
      ORDER BY s.voter_count DESC, s.part_no ASC, s.item_key ASC
      LIMIT v_limit
    ),
    families AS (
      SELECT
        fk.part_no,
        fk.house_number,
        fk.total_members,
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(v.v_address), ''), v.v_address_l1, '')) AS address,
        pg_catalog.count(CASE WHEN (v.has_voted IS TRUE OR v.favor_status = 'voted') THEN 1 END)::bigint AS voted_members,
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'id', v.id,
            'slnoinpart', v.slnoinpart,
            'epic_number', v.epic_number,
            'applicant_full_name', v.applicant_full_name,
            'applicant_full_name_l1', v.applicant_full_name_l1,
            'age', v.age,
            'gender', v.gender,
            'ac_no', v.ac_no,
            'part_no', fk.part_no,
            'house_number', fk.house_number,
            'v_address', v.v_address,
            'v_address_l1', v.v_address_l1,
            'booth_address', v.booth_address,
            'booth_address_l1', v.booth_address_l1,
            'mobile_number', v.mobile_number,
            'favor_status', v.favor_status,
            'has_voted', (v.has_voted IS TRUE OR v.favor_status = 'voted')
          )
          ORDER BY v.slnoinpart ASC NULLS LAST, v.id ASC
        ) AS members
      FROM family_keys fk
      JOIN public.voters v
        ON v.tenant_id = p_tenant_id
       AND v.part_no = fk.part_no
       AND v.house_number = fk.house_number
       AND v.is_dead IS NOT TRUE
      GROUP BY fk.part_no, fk.house_number, fk.total_members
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
        ORDER BY f.total_members DESC, f.part_no ASC, f.house_number ASC
      ),
      '[]'::jsonb
    )
    INTO v_groups
    FROM families f;
  ELSE
    WITH house_hits AS (
      SELECT s.part_no, s.item_key AS house_number
      FROM public.voter_group_summaries s
      WHERE s.tenant_id = p_tenant_id
        AND s.group_type = 'house_number'
        AND s.part_no <> 'ALL'
        AND s.voter_count >= 2
        AND (v_part IN ('ALL', 'all') OR s.part_no = v_part)
        AND s.item_key ILIKE '%' || v_search || '%'
      ORDER BY s.voter_count DESC
      LIMIT 120
    ),
    voter_hits AS (
      SELECT DISTINCT
        v.part_no,
        pg_catalog.btrim(v.house_number) AS house_number
      FROM public.voters v
      WHERE v.tenant_id = p_tenant_id
        AND v.is_dead IS NOT TRUE
        AND v.house_number IS NOT NULL
        AND v.house_number <> ''
        AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
        AND (
          v.applicant_full_name ILIKE '%' || v_search || '%'
          OR v.applicant_full_name_l1 ILIKE '%' || v_search || '%'
          OR v.epic_number ILIKE '%' || v_search || '%'
        )
      LIMIT 200
    ),
    candidate_keys AS (
      SELECT part_no, house_number FROM house_hits
      UNION
      SELECT part_no, house_number FROM voter_hits
    ),
    family_keys AS MATERIALIZED (
      SELECT
        s.part_no,
        s.item_key AS house_number,
        s.voter_count AS total_members
      FROM candidate_keys ck
      JOIN public.voter_group_summaries s
        ON s.tenant_id = p_tenant_id
       AND s.group_type = 'house_number'
       AND s.part_no = ck.part_no
       AND s.item_key = ck.house_number
       AND s.voter_count >= 2
      WHERE pg_catalog.lower(s.item_key) NOT IN ('0', 'na', 'n/a', 'nil', 'none', 'others')
        AND (
          p_cursor_total IS NULL
          OR s.voter_count < p_cursor_total
          OR (
            s.voter_count = p_cursor_total
            AND (
              s.part_no > COALESCE(p_cursor_part, '')
              OR (s.part_no = COALESCE(p_cursor_part, '') AND s.item_key > COALESCE(p_cursor_house, ''))
            )
          )
        )
      ORDER BY s.voter_count DESC, s.part_no ASC, s.item_key ASC
      LIMIT v_limit
    ),
    families AS (
      SELECT
        fk.part_no,
        fk.house_number,
        fk.total_members,
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(v.v_address), ''), v.v_address_l1, '')) AS address,
        pg_catalog.count(CASE WHEN (v.has_voted IS TRUE OR v.favor_status = 'voted') THEN 1 END)::bigint AS voted_members,
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'id', v.id,
            'slnoinpart', v.slnoinpart,
            'epic_number', v.epic_number,
            'applicant_full_name', v.applicant_full_name,
            'applicant_full_name_l1', v.applicant_full_name_l1,
            'age', v.age,
            'gender', v.gender,
            'ac_no', v.ac_no,
            'part_no', fk.part_no,
            'house_number', fk.house_number,
            'v_address', v.v_address,
            'v_address_l1', v.v_address_l1,
            'booth_address', v.booth_address,
            'booth_address_l1', v.booth_address_l1,
            'mobile_number', v.mobile_number,
            'favor_status', v.favor_status,
            'has_voted', (v.has_voted IS TRUE OR v.favor_status = 'voted')
          )
          ORDER BY v.slnoinpart ASC NULLS LAST, v.id ASC
        ) AS members
      FROM family_keys fk
      JOIN public.voters v
        ON v.tenant_id = p_tenant_id
       AND v.part_no = fk.part_no
       AND v.house_number = fk.house_number
       AND v.is_dead IS NOT TRUE
      GROUP BY fk.part_no, fk.house_number, fk.total_members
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
        ORDER BY f.total_members DESC, f.part_no ASC, f.house_number ASC
      ),
      '[]'::jsonb
    )
    INTO v_groups
    FROM families f;
  END IF;

  v_cnt := pg_catalog.jsonb_array_length(v_groups);
  IF v_cnt > 0 THEN
    v_last_obj := v_groups -> (v_cnt - 1);
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'groups', v_groups,
    'count', v_cnt,
    'next_cursor_total', CASE WHEN v_last_obj IS NOT NULL THEN (v_last_obj->>'total_members')::bigint ELSE NULL END,
    'next_cursor_part', CASE WHEN v_last_obj IS NOT NULL THEN v_last_obj->>'part_no' ELSE NULL END,
    'next_cursor_house', CASE WHEN v_last_obj IS NOT NULL THEN v_last_obj->>'house_number' ELSE NULL END
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) TO authenticated;
