-- ============================================================================
-- Fix Family Grouping & Member Payload (`get_tenant_family_voting_groups`)
-- Fixes:
--   1. Excludes oversized chawl/plot numbers (> 15 voters sharing one generic
--      plot/survey number like '214' or '134') from unsorted top families so
--      genuine 2-15 member households appear instead of 500-stranger crowds.
--   2. When searching (`v_search <> ''`), splits any > 15 voter plot/chawl
--      groups by normalized surname so families inside large plots stay
--      grouped properly rather than dumping hundreds of unrelated people.
--   3. Includes all voter detail fields (`relation_full_name`,
--      `relation_full_name_l1`, `relation_type`, first/last names, caste,
--      education, profession, nagar, society, birthday, etc.) in `members` so
--      opening any family member shows full details including Relation.
-- ============================================================================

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
        AND s.voter_count BETWEEN 2 AND 15
        AND (v_part IN ('ALL', 'all') OR s.part_no = v_part)
        AND pg_catalog.lower(s.item_key) NOT IN ('0', 'na', 'n/a', 'nil', 'none', 'others', '-')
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
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(v.v_address), ''), '')) AS v_address,
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(v.v_address_l1), ''), '')) AS v_address_l1,
        pg_catalog.count(CASE WHEN (v.has_voted IS TRUE OR v.favor_status = 'voted') THEN 1 END)::bigint AS voted_members,
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'id', v.id,
            'tenant_id', v.tenant_id,
            'slnoinpart', v.slnoinpart,
            'epic_number', v.epic_number,
            'applicant_full_name', v.applicant_full_name,
            'applicant_full_name_l1', v.applicant_full_name_l1,
            'applicant_first_name', v.applicant_first_name,
            'applicant_first_name_l1', v.applicant_first_name_l1,
            'applicant_last_name', v.applicant_last_name,
            'applicant_last_name_l1', v.applicant_last_name_l1,
            'relation_full_name', v.relation_full_name,
            'relation_full_name_l1', v.relation_full_name_l1,
            'relation_type', v.relation_type,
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
            'party_worker', v.party_worker,
            'visited_by', v.visited_by,
            'caste', v.caste,
            'nagar', v.nagar,
            'society', v.society,
            'education', v.education,
            'profession', v.profession,
            'survey_status', v.survey_status,
            'favor_status', v.favor_status,
            'party', v.party,
            'is_dead', v.is_dead,
            'is_special', v.is_special,
            'birthday', v.birthday,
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
          'address', COALESCE(NULLIF(f.v_address, ''), f.v_address_l1, ''),
          'v_address', f.v_address,
          'v_address_l1', f.v_address_l1,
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
      SELECT s.part_no, s.item_key AS house_number, s.voter_count
      FROM public.voter_group_summaries s
      WHERE s.tenant_id = p_tenant_id
        AND s.group_type = 'house_number'
        AND s.part_no <> 'ALL'
        AND s.voter_count >= 2
        AND (v_part IN ('ALL', 'all') OR s.part_no = v_part)
        AND pg_catalog.lower(s.item_key) NOT IN ('0', 'na', 'n/a', 'nil', 'none', 'others', '-')
        AND s.item_key ILIKE '%' || v_search || '%'
      ORDER BY s.voter_count ASC
      LIMIT 80
    ),
    voter_hits AS (
      SELECT
        v.part_no,
        pg_catalog.btrim(v.house_number) AS house_number,
        pg_catalog.lower(pg_catalog.btrim(COALESCE(v.applicant_last_name_l1, v.applicant_last_name, ''))) AS hit_surname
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
      LIMIT 150
    ),
    candidate_keys AS (
      SELECT part_no, house_number, NULL::text AS filter_surname FROM house_hits
      UNION
      SELECT
        vh.part_no,
        vh.house_number,
        CASE WHEN s.voter_count > 15 THEN vh.hit_surname ELSE NULL::text END AS filter_surname
      FROM voter_hits vh
      JOIN public.voter_group_summaries s
        ON s.tenant_id = p_tenant_id
       AND s.group_type = 'house_number'
       AND s.part_no = vh.part_no
       AND s.item_key = vh.house_number
    ),
    matched_voters AS (
      SELECT
        ck.part_no,
        ck.house_number,
        COALESCE(
          ck.filter_surname,
          CASE
            WHEN s.voter_count > 15 THEN NULLIF(pg_catalog.lower(pg_catalog.btrim(COALESCE(v.applicant_last_name_l1, v.applicant_last_name, ''))), '')
            ELSE ''
          END,
          ''
        ) AS family_suffix,
        v.*
      FROM candidate_keys ck
      JOIN public.voter_group_summaries s
        ON s.tenant_id = p_tenant_id
       AND s.group_type = 'house_number'
       AND s.part_no = ck.part_no
       AND s.item_key = ck.house_number
      JOIN public.voters v
        ON v.tenant_id = p_tenant_id
       AND v.part_no = ck.part_no
       AND v.house_number = ck.house_number
       AND v.is_dead IS NOT TRUE
      WHERE ck.filter_surname IS NULL
         OR pg_catalog.lower(pg_catalog.btrim(COALESCE(v.applicant_last_name_l1, v.applicant_last_name, ''))) = ck.filter_surname
    ),
    families AS (
      SELECT
        mv.part_no,
        mv.house_number,
        mv.family_suffix,
        pg_catalog.count(*)::bigint AS total_members,
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(mv.v_address), ''), '')) AS v_address,
        pg_catalog.max(COALESCE(NULLIF(pg_catalog.btrim(mv.v_address_l1), ''), '')) AS v_address_l1,
        pg_catalog.count(CASE WHEN (mv.has_voted IS TRUE OR mv.favor_status = 'voted') THEN 1 END)::bigint AS voted_members,
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'id', mv.id,
            'tenant_id', mv.tenant_id,
            'slnoinpart', mv.slnoinpart,
            'epic_number', mv.epic_number,
            'applicant_full_name', mv.applicant_full_name,
            'applicant_full_name_l1', mv.applicant_full_name_l1,
            'applicant_first_name', mv.applicant_first_name,
            'applicant_first_name_l1', mv.applicant_first_name_l1,
            'applicant_last_name', mv.applicant_last_name,
            'applicant_last_name_l1', mv.applicant_last_name_l1,
            'relation_full_name', mv.relation_full_name,
            'relation_full_name_l1', mv.relation_full_name_l1,
            'relation_type', mv.relation_type,
            'age', mv.age,
            'gender', mv.gender,
            'ac_no', mv.ac_no,
            'part_no', mv.part_no,
            'house_number', mv.house_number,
            'v_address', mv.v_address,
            'v_address_l1', mv.v_address_l1,
            'booth_address', mv.booth_address,
            'booth_address_l1', mv.booth_address_l1,
            'mobile_number', mv.mobile_number,
            'party_worker', mv.party_worker,
            'visited_by', mv.visited_by,
            'caste', mv.caste,
            'nagar', mv.nagar,
            'society', mv.society,
            'education', mv.education,
            'profession', mv.profession,
            'survey_status', mv.survey_status,
            'favor_status', mv.favor_status,
            'party', mv.party,
            'is_dead', mv.is_dead,
            'is_special', mv.is_special,
            'birthday', mv.birthday,
            'has_voted', (mv.has_voted IS TRUE OR mv.favor_status = 'voted')
          )
          ORDER BY mv.slnoinpart ASC NULLS LAST, mv.id ASC
        ) AS members
      FROM matched_voters mv
      GROUP BY mv.part_no, mv.house_number, mv.family_suffix
      HAVING pg_catalog.count(*) >= 2
      ORDER BY pg_catalog.count(*) DESC, mv.part_no ASC, mv.house_number ASC
      LIMIT v_limit
    )
    SELECT COALESCE(
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'group_key', f.part_no || '::' || f.house_number || CASE WHEN f.family_suffix <> '' THEN '::' || f.family_suffix ELSE '' END,
          'part_no', f.part_no,
          'house_number', f.house_number,
          'address', COALESCE(NULLIF(f.v_address, ''), f.v_address_l1, ''),
          'v_address', f.v_address,
          'v_address_l1', f.v_address_l1,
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

NOTIFY pgrst, 'reload schema';

