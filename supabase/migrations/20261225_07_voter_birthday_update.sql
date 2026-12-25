-- ============================================================================
-- Migration: 20261225_07_voter_birthday_update.sql
-- Purpose:
--   1. Allow public.update_tenant_voter to persist `birthday` (DATE) from
--      p_payload->>'birthday' (YYYY-MM-DD, or empty string to clear) and
--      include v_old.birthday / v_new.birthday in the no-op guard so setting
--      only a voter's birthday always persists cleanly.
--   2. Add partial index on (tenant_id, birthday) WHERE birthday IS NOT NULL
--      so the Birthday Wise page loads rapidly.
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_voters_tenant_birthday
  ON public.voters (tenant_id, birthday)
  WHERE birthday IS NOT NULL;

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
      birthday                = CASE WHEN p_payload ? 'birthday' THEN NULLIF(pg_catalog.btrim(p_payload->>'birthday'),'')::date ELSE v.birthday END,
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
      v_old.mobile_number, v_old.birthday, v_old.party, v_old.favor_status, v_old.survey_status, v_old.visited_by,
      v_old.has_voted, v_old.is_special, v_old.slnoinpart, v_old.epic_number)
     IS NOT DISTINCT FROM
     (v_new.applicant_full_name, v_new.applicant_full_name_l1, v_new.applicant_last_name, v_new.applicant_last_name_l1,
      v_new.relation_full_name, v_new.relation_full_name_l1, v_new.age, v_new.gender, v_new.is_dead,
      v_new.house_number, v_new.part_no, v_new.v_address, v_new.v_address_l1,
      v_new.caste, v_new.education, v_new.nagar, v_new.profession, v_new.society,
      v_new.mobile_number, v_new.birthday, v_new.party, v_new.favor_status, v_new.survey_status, v_new.visited_by,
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

GRANT EXECUTE ON FUNCTION public.update_tenant_voter(UUID, UUID, JSONB) TO authenticated;
NOTIFY pgrst, 'reload schema';

