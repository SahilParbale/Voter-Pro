-- ============================================================================
-- Chunked Zero-Timeout Tenant Voter Replacement RPCs
-- Breaks wipe (3,000 rows/call), insert (1,500 rows/call), and summary rebuild
-- into fast <5s calls so 57014 statement timeouts never occur.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_clear_voters_chunk(
  p_tenant_id UUID,
  p_limit     INTEGER DEFAULT 3000
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_deleted BIGINT := 0;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;

  -- Clear dependent summary tables cleanly when present
  DELETE FROM public.voter_duplicate_group_members WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_duplicate_groups WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_group_summaries WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_booth_stats WHERE tenant_id = p_tenant_id;

  WITH target AS (
    SELECT v.id
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
    LIMIT LEAST(GREATEST(COALESCE(p_limit, 3000), 100), 10000)
  )
  DELETE FROM public.voters v
  USING target t
  WHERE v.tenant_id = p_tenant_id AND v.id = t.id;

  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_apply_staged_chunk(
  p_job_id    UUID,
  p_tenant_id UUID,
  p_start_row BIGINT,
  p_end_row   BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_applied BIGINT := 0;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.tenant_import_jobs j
    WHERE j.id = p_job_id AND j.tenant_id = p_tenant_id AND j.status IN ('IMPORTING', 'FINALIZING')
  ) THEN
    RAISE EXCEPTION 'Import job not in active state' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.voters (
    tenant_id, epic_number, slnoinpart,
    applicant_full_name, applicant_full_name_l1,
    applicant_first_name, applicant_first_name_l1,
    applicant_last_name, applicant_last_name_l1,
    relation_full_name, relation_full_name_l1, relation_type,
    house_number, age, gender,
    v_address, v_address_l1, booth_address, booth_address_l1,
    part_no, ac_no, section_no, mobile_number, birthday
  )
  SELECT
    p_tenant_id,
    NULLIF(s.payload->>'epic_number', ''),
    NULLIF(s.payload->>'slnoinpart', '')::integer,
    NULLIF(s.payload->>'applicant_full_name', ''),
    NULLIF(s.payload->>'applicant_full_name_l1', ''),
    NULLIF(s.payload->>'applicant_first_name', ''),
    NULLIF(s.payload->>'applicant_first_name_l1', ''),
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
    NULLIF(s.payload->>'section_no', ''),
    NULLIF(s.payload->>'mobile_number', ''),
    NULLIF(s.payload->>'birthday', '')::date
  FROM public.voter_import_staging s
  WHERE s.job_id = p_job_id
    AND s.tenant_id = p_tenant_id
    AND s.row_num BETWEEN p_start_row AND p_end_row
  ORDER BY s.row_num ASC
  ON CONFLICT (tenant_id, epic_number) DO UPDATE
    SET slnoinpart              = EXCLUDED.slnoinpart,
        applicant_full_name     = EXCLUDED.applicant_full_name,
        applicant_full_name_l1  = EXCLUDED.applicant_full_name_l1,
        applicant_first_name    = EXCLUDED.applicant_first_name,
        applicant_first_name_l1 = EXCLUDED.applicant_first_name_l1,
        applicant_last_name     = EXCLUDED.applicant_last_name,
        applicant_last_name_l1  = EXCLUDED.applicant_last_name_l1,
        relation_full_name      = EXCLUDED.relation_full_name,
        relation_full_name_l1   = EXCLUDED.relation_full_name_l1,
        relation_type           = EXCLUDED.relation_type,
        house_number            = EXCLUDED.house_number,
        age                     = EXCLUDED.age,
        gender                  = EXCLUDED.gender,
        v_address               = EXCLUDED.v_address,
        v_address_l1            = EXCLUDED.v_address_l1,
        booth_address           = EXCLUDED.booth_address,
        booth_address_l1        = EXCLUDED.booth_address_l1,
        part_no                 = EXCLUDED.part_no,
        ac_no                   = EXCLUDED.ac_no,
        section_no              = EXCLUDED.section_no,
        mobile_number           = EXCLUDED.mobile_number,
        birthday                = EXCLUDED.birthday,
        updated_at              = pg_catalog.now();

  GET DIAGNOSTICS v_applied = ROW_COUNT;
  RETURN v_applied;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_rebuild_tenant_group_summaries(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_sum_rows BIGINT := 0;
BEGIN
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
  RETURN v_sum_rows;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_rebuild_tenant_duplicates(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_dup_groups BIGINT := 0;
  v_rec        RECORD;
  v_gid        BIGINT;
BEGIN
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

  RETURN v_dup_groups;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_finalize_replaced_roll(
  p_job_id          UUID,
  p_tenant_id       UUID,
  p_new_tenant_name TEXT DEFAULT NULL
)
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
  v_age_18_25    BIGINT := 0;
  v_age_26_35    BIGINT := 0;
  v_age_36_45    BIGINT := 0;
  v_age_46_59    BIGINT := 0;
  v_age_60_plus  BIGINT := 0;
  v_gender_m     BIGINT := 0;
  v_gender_f     BIGINT := 0;
  v_new_ver      BIGINT := 0;
  v_stats        JSONB;
BEGIN
  DELETE FROM public.voter_import_staging WHERE job_id = p_job_id;

  IF p_new_tenant_name IS NOT NULL AND NULLIF(pg_catalog.btrim(p_new_tenant_name), '') IS NOT NULL THEN
    UPDATE public.tenants
    SET name = pg_catalog.btrim(p_new_tenant_name),
        updated_at = pg_catalog.now()
    WHERE id = p_tenant_id;
  END IF;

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

  SELECT pg_catalog.count(*)::bigint
  INTO v_dup_groups
  FROM public.voter_duplicate_groups dg
  WHERE dg.tenant_id = p_tenant_id;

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

  v_new_ver := public._bump_tenant_summary_version(p_tenant_id);

  UPDATE public.tenant_import_jobs
  SET status = 'READY',
      applied_row_count = v_total_voters,
      updated_at = pg_catalog.now()
  WHERE id = p_job_id;

  RETURN pg_catalog.jsonb_build_object(
    'job_id', p_job_id,
    'status', 'READY',
    'total_voters', v_total_voters,
    'duplicate_groups', v_dup_groups,
    'summary_version', v_new_ver
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_clear_voters_chunk(UUID, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.admin_apply_staged_chunk(UUID, UUID, BIGINT, BIGINT) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.admin_rebuild_tenant_group_summaries(UUID) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.admin_rebuild_tenant_duplicates(UUID) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.admin_finalize_replaced_roll(UUID, UUID, TEXT) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.admin_clear_voters_chunk(UUID, INTEGER) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_apply_staged_chunk(UUID, UUID, BIGINT, BIGINT) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_rebuild_tenant_group_summaries(UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_rebuild_tenant_duplicates(UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.admin_finalize_replaced_roll(UUID, UUID, TEXT) TO service_role;

NOTIFY pgrst, 'reload schema';
