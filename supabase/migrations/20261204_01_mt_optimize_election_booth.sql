-- ============================================================================
-- M7: Performance & Query Optimizations for Election & Booth Management
-- Prerequisite: M1-M6 completed on wqmemdlmamqojtmzcoja
-- Optimizations:
--   1. Precomputed per-booth turnout table `public.voter_booth_stats` + O(1) deltas
--   2. Precomputed `first_name` in `public.voter_group_summaries` + incremental deltas
--   3. Targeted partial & composite indexes for Pending/Voted, Missing Edu/Prof,
--      First Names, Favour Breakdown, Family Houses, and Mobile Voters
--   4. Keyset cursor pagination RPCs (zero OFFSET degradation)
-- Preserves:
--   - Strict tenant_id RLS, zero service_role direct table access, zero dynamic SQL
--   - Polling RPCs (`mark_voter_poll_status`, `bulk_mark_voters_voted`) remain Lock 1 SHARED only
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Precomputed Per-Booth Voting Stats (`voter_booth_stats`)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.voter_booth_stats (
  tenant_id    UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  part_no      TEXT NOT NULL,
  total_voters BIGINT NOT NULL DEFAULT 0,
  voted_count  BIGINT NOT NULL DEFAULT 0,
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  PRIMARY KEY (tenant_id, part_no)
);

ALTER TABLE public.voter_booth_stats ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS booth_stats_select ON public.voter_booth_stats;
CREATE POLICY booth_stats_select ON public.voter_booth_stats
  FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

REVOKE ALL ON public.voter_booth_stats FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON public.voter_booth_stats TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. Extend `_extract_voter_group_keys` + `_apply_voter_summary_deltas` with `first_name`
-- ----------------------------------------------------------------------------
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
        NULLIF(pg_catalog.btrim(p_row.applicant_first_name), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name, p_row.applicant_full_name_l1, '')), ' ', 1)
      )) AS fn_mr,
      NULLIF(pg_catalog.btrim(COALESCE(
        NULLIF(pg_catalog.btrim(p_row.applicant_first_name_l1), ''),
        pg_catalog.split_part(pg_catalog.btrim(COALESCE(p_row.applicant_full_name_l1, '')), ' ', 1)
      )), '') AS fn_en,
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
    SELECT 'first_name'::text AS gt, b.fn_mr AS ik, b.fn_mr AS il, b.fn_en AS ile, b.p_no FROM base b WHERE b.fn_mr <> ''
    UNION ALL
    SELECT 'last_name'::text, b.ln_mr, b.ln_mr, b.ln_en, b.p_no FROM base b WHERE b.ln_mr <> ''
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

      IF v_rec.group_type IN ('first_name', 'last_name', 'address')
         AND COALESCE(v_rem_count, 0) > 0
         AND (
           (v_rec.add_en IS NOT NULL AND (v_cur_en IS NULL OR v_rec.add_en COLLATE "C" > v_cur_en COLLATE "C"))
           OR (v_rec.rem_en IS NOT NULL AND v_cur_en IS NOT DISTINCT FROM v_rec.rem_en)
         ) THEN
        IF v_rec.group_type = 'first_name' THEN
          SELECT pg_catalog.max(
            NULLIF(pg_catalog.btrim(COALESCE(
              NULLIF(pg_catalog.btrim(v.applicant_first_name_l1), ''),
              pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name_l1, '')), ' ', 1)
            )), '') COLLATE "C"
          ) INTO v_recomp_en
          FROM public.voters v
          WHERE v.tenant_id = p_tenant_id
            AND (v_rec.part_no = 'ALL' OR COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') = v_rec.part_no)
            AND pg_catalog.btrim(COALESCE(
              NULLIF(pg_catalog.btrim(v.applicant_first_name), ''),
              pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' ', 1)
            )) = v_rec.item_key;
        ELSIF v_rec.group_type = 'last_name' THEN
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

-- ----------------------------------------------------------------------------
-- 3. Update `_apply_dashboard_deltas` + `_refresh_tenant_summaries_core` for `voter_booth_stats`
-- ----------------------------------------------------------------------------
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
  v_old_voted BOOLEAN := (p_old_row.id IS NOT NULL AND (p_old_row.has_voted IS TRUE OR p_old_row.favor_status = 'voted'));
  v_new_voted BOOLEAN := (p_new_row.id IS NOT NULL AND (p_new_row.has_voted IS TRUE OR p_new_row.favor_status = 'voted'));
  v_total_d   BIGINT  := (CASE WHEN p_new_row.id IS NOT NULL THEN 1 ELSE 0 END) - (CASE WHEN p_old_row.id IS NOT NULL THEN 1 ELSE 0 END);
  v_voted_d   BIGINT  := (CASE WHEN v_new_voted THEN 1 ELSE 0 END) - (CASE WHEN v_old_voted THEN 1 ELSE 0 END);
  v_spec_d    BIGINT  := (CASE WHEN p_new_row.id IS NOT NULL AND p_new_row.is_special IS TRUE THEN 1 ELSE 0 END)
                       - (CASE WHEN p_old_row.id IS NOT NULL AND p_old_row.is_special IS TRUE THEN 1 ELSE 0 END);
  v_old_ab    TEXT    := CASE WHEN p_old_row.id IS NOT NULL THEN public._voter_age_bucket(p_old_row.age) ELSE NULL END;
  v_new_ab    TEXT    := CASE WHEN p_new_row.id IS NOT NULL THEN public._voter_age_bucket(p_new_row.age) ELSE NULL END;
  v_old_gb    TEXT    := CASE WHEN p_old_row.id IS NOT NULL THEN public._voter_gender_bucket(p_old_row.gender) ELSE NULL END;
  v_new_gb    TEXT    := CASE WHEN p_new_row.id IS NOT NULL THEN public._voter_gender_bucket(p_new_row.gender) ELSE NULL END;
  v_old_part  TEXT    := CASE WHEN p_old_row.id IS NOT NULL THEN COALESCE(NULLIF(pg_catalog.btrim(p_old_row.part_no), ''), 'Others') ELSE NULL END;
  v_new_part  TEXT    := CASE WHEN p_new_row.id IS NOT NULL THEN COALESCE(NULLIF(pg_catalog.btrim(p_new_row.part_no), ''), 'Others') ELSE NULL END;
  v_cur_stats JSONB;
  v_cur_tot   BIGINT;
  v_val       BIGINT;
  v_b         RECORD;
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  IF v_total_d = 0 AND v_voted_d = 0 AND v_spec_d = 0 AND COALESCE(p_dup_group_delta, 0) = 0
     AND v_old_ab IS NOT DISTINCT FROM v_new_ab AND v_old_gb IS NOT DISTINCT FROM v_new_gb
     AND v_old_part IS NOT DISTINCT FROM v_new_part THEN
    RETURN;
  END IF;

  -- Maintain per-booth voting stats in strict sorted part_no order (deadlock-free)
  FOR v_b IN
    SELECT
      agg.part_no,
      pg_catalog.sum(agg.td)::bigint AS td,
      pg_catalog.sum(agg.vd)::bigint AS vd
    FROM (
      SELECT v_old_part AS part_no, -1::bigint AS td, (CASE WHEN v_old_voted THEN -1::bigint ELSE 0::bigint END) AS vd
      WHERE v_old_part IS NOT NULL
      UNION ALL
      SELECT v_new_part AS part_no, 1::bigint AS td, (CASE WHEN v_new_voted THEN 1::bigint ELSE 0::bigint END) AS vd
      WHERE v_new_part IS NOT NULL
    ) agg
    GROUP BY agg.part_no
    HAVING pg_catalog.sum(agg.td) <> 0 OR pg_catalog.sum(agg.vd) <> 0
    ORDER BY agg.part_no ASC
  LOOP
    INSERT INTO public.voter_booth_stats (tenant_id, part_no, total_voters, voted_count, updated_at)
    VALUES (p_tenant_id, v_b.part_no, GREATEST(v_b.td, 0), GREATEST(v_b.vd, 0), pg_catalog.now())
    ON CONFLICT (tenant_id, part_no) DO UPDATE
      SET total_voters = GREATEST(public.voter_booth_stats.total_voters + v_b.td, 0),
          voted_count  = GREATEST(public.voter_booth_stats.voted_count + v_b.vd, 0),
          updated_at   = pg_catalog.now();
  END LOOP;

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

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 1));
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_tenant_id::text, 2));

  INSERT INTO public._internal_rebuild_locks (tenant_id, backend_pid, locked_at)
  VALUES (p_tenant_id, pg_catalog.pg_backend_pid(), pg_catalog.now())
  ON CONFLICT (tenant_id) DO UPDATE
    SET backend_pid = EXCLUDED.backend_pid,
        locked_at   = EXCLUDED.locked_at;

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

  -- Rebuild precomputed per-booth stats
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

-- Re-lock internal helpers strictly
REVOKE ALL ON FUNCTION public._apply_voter_summary_deltas(UUID, public.voters, public.voters) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public._apply_dashboard_deltas(UUID, public.voters, public.voters, BIGINT) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public._refresh_tenant_summaries_core(UUID) FROM PUBLIC, anon, authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 4. Targeted Composite & Partial Indexes for Booth & Election Management
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_voters_tenant_part_voted_slno
  ON public.voters (tenant_id, part_no, COALESCE(slnoinpart, 2147483647) ASC, id ASC)
  WHERE (has_voted IS TRUE OR favor_status = 'voted');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_part_pending_slno
  ON public.voters (tenant_id, part_no, COALESCE(slnoinpart, 2147483647) ASC, id ASC)
  WHERE (has_voted IS NOT TRUE AND COALESCE(favor_status, '') <> 'voted');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_pending_slno
  ON public.voters (tenant_id, COALESCE(slnoinpart, 2147483647) ASC, id ASC)
  WHERE (has_voted IS NOT TRUE AND COALESCE(favor_status, '') <> 'voted');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_missing_edu
  ON public.voters (tenant_id, COALESCE(applicant_full_name, '') ASC, id ASC)
  WHERE (education IS NULL OR education = '');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_missing_prof
  ON public.voters (tenant_id, COALESCE(applicant_full_name, '') ASC, id ASC)
  WHERE (profession IS NULL OR profession = '');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_first_name
  ON public.voters (tenant_id, applicant_first_name);

CREATE INDEX IF NOT EXISTS idx_voters_tenant_first_name_l1
  ON public.voters (tenant_id, applicant_first_name_l1);

CREATE INDEX IF NOT EXISTS idx_voters_tenant_part_favor
  ON public.voters (tenant_id, part_no, favor_status);

CREATE INDEX IF NOT EXISTS idx_voters_tenant_family_house
  ON public.voters (tenant_id, part_no, house_number, slnoinpart ASC NULLS LAST, id ASC)
  WHERE (is_dead IS NOT TRUE AND house_number IS NOT NULL AND house_number <> '');

CREATE INDEX IF NOT EXISTS idx_voters_tenant_mobile
  ON public.voters (tenant_id, part_no, COALESCE(slnoinpart, 2147483647) ASC, id ASC)
  WHERE (mobile_number IS NOT NULL AND mobile_number <> '');

-- ----------------------------------------------------------------------------
-- 5. Fast Precomputed & Keyset Cursor RPCs (Zero OFFSET Degradation)
-- ----------------------------------------------------------------------------
-- 5a. O(1) Booth Voting Stats from precomputed voter_booth_stats / voter_dashboard_stats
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
    SELECT COALESCE(bs.total_voters, 0), COALESCE(bs.voted_count, 0)
    INTO v_total, v_voted
    FROM public.voter_booth_stats bs
    WHERE bs.tenant_id = p_tenant_id
      AND bs.part_no = v_part;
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

-- 5b. Fast Precomputed First Names from voter_group_summaries (replaces 64k GROUP BY)
DROP FUNCTION IF EXISTS public.get_tenant_first_name_counts(UUID, TEXT, INTEGER);
CREATE OR REPLACE FUNCTION public.get_tenant_first_name_counts(
  p_tenant_id UUID,
  p_search    TEXT DEFAULT '',
  p_limit     INTEGER DEFAULT 100
)
RETURNS TABLE (
  id          BIGINT,
  first_name  TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT s.id, s.item_key AS first_name, s.voter_count
  FROM public.voter_group_summaries s
  WHERE s.tenant_id = p_tenant_id
    AND s.group_type = 'first_name'
    AND s.part_no = 'ALL'
    AND (
      COALESCE(pg_catalog.btrim(p_search), '') = ''
      OR s.item_label ILIKE '%' || pg_catalog.btrim(p_search) || '%'
      OR COALESCE(s.item_label_en, '') ILIKE '%' || pg_catalog.btrim(p_search) || '%'
      OR s.item_key ILIKE '%' || pg_catalog.btrim(p_search) || '%'
    )
  ORDER BY s.voter_count DESC, s.id ASC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 100), 1), 250);
$$;

CREATE OR REPLACE FUNCTION public.get_tenant_first_name_counts_cursor(
  p_tenant_id    UUID,
  p_search       TEXT DEFAULT '',
  p_cursor_count BIGINT DEFAULT NULL,
  p_cursor_id    BIGINT DEFAULT NULL,
  p_limit        INTEGER DEFAULT 50
)
RETURNS TABLE (
  id          BIGINT,
  first_name  TEXT,
  first_name_en TEXT,
  voter_count BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT s.id, s.item_key AS first_name, s.item_label_en AS first_name_en, s.voter_count
  FROM public.voter_group_summaries s
  WHERE s.tenant_id = p_tenant_id
    AND s.group_type = 'first_name'
    AND s.part_no = 'ALL'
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
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 150);
$$;

-- 5c. Booth Voters Keyset Cursor RPC (Voted / Pending)
CREATE OR REPLACE FUNCTION public.get_tenant_booth_voters_cursor(
  p_tenant_id   UUID,
  p_voted       BOOLEAN,
  p_part_no     TEXT DEFAULT 'ALL',
  p_search      TEXT DEFAULT '',
  p_cursor_slno INTEGER DEFAULT NULL,
  p_cursor_id   UUID DEFAULT NULL,
  p_limit       INTEGER DEFAULT 50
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
  v_limit  INTEGER := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100);
  v_items  JSONB;
  v_last_s INTEGER;
  v_last_id UUID;
BEGIN
  WITH page_rows AS (
    SELECT
      v.id, v.slnoinpart, v.epic_number, v.applicant_full_name, v.applicant_full_name_l1,
      v.relation_full_name, v.relation_full_name_l1, v.house_number, v.age, v.gender,
      v.v_address, v.v_address_l1, v.part_no, v.mobile_number, v.caste, v.nagar,
      v.society, v.education, v.profession, v.party_worker, v.favor_status,
      v.survey_status, v.has_voted, v.is_special, v.is_dead
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND (
        (p_voted IS TRUE AND (v.has_voted IS TRUE OR v.favor_status = 'voted'))
        OR (p_voted IS NOT TRUE AND v.has_voted IS NOT TRUE AND COALESCE(v.favor_status, '') <> 'voted')
      )
      AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
      AND (
        v_search = ''
        OR COALESCE(v.applicant_full_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.applicant_full_name_l1, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.epic_number, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.mobile_number, '') ILIKE '%' || v_search || '%'
      )
      AND (
        p_cursor_id IS NULL
        OR (
          COALESCE(v.slnoinpart, 2147483647) > COALESCE(p_cursor_slno, 2147483647)
          OR (COALESCE(v.slnoinpart, 2147483647) = COALESCE(p_cursor_slno, 2147483647) AND v.id > p_cursor_id)
        )
      )
    ORDER BY COALESCE(v.slnoinpart, 2147483647) ASC, v.id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) ORDER BY COALESCE(r.slnoinpart, 2147483647) ASC, r.id ASC), '[]'::jsonb),
    (SELECT r2.slnoinpart FROM page_rows r2 ORDER BY COALESCE(r2.slnoinpart, 2147483647) DESC, r2.id DESC LIMIT 1),
    (SELECT r2.id FROM page_rows r2 ORDER BY COALESCE(r2.slnoinpart, 2147483647) DESC, r2.id DESC LIMIT 1)
  INTO v_items, v_last_s, v_last_id
  FROM page_rows r;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_cursor_slno', v_last_s,
    'next_cursor_id', v_last_id
  );
END;
$$;

-- 5d. Missing Education/Profession Keyset Cursor RPC (Partial Index Backed)
CREATE OR REPLACE FUNCTION public.get_tenant_voters_missing_field_cursor(
  p_tenant_id   UUID,
  p_field       TEXT,
  p_part_no     TEXT DEFAULT 'ALL',
  p_search      TEXT DEFAULT '',
  p_cursor_name TEXT DEFAULT NULL,
  p_cursor_id   UUID DEFAULT NULL,
  p_limit       INTEGER DEFAULT 50
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_field  TEXT := pg_catalog.lower(pg_catalog.btrim(COALESCE(p_field, '')));
  v_part   TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
  v_search TEXT := pg_catalog.btrim(COALESCE(p_search, ''));
  v_limit  INTEGER := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100);
  v_items  JSONB;
  v_last_n TEXT;
  v_last_id UUID;
BEGIN
  IF v_field NOT IN ('education', 'profession') THEN
    RAISE EXCEPTION 'Invalid field: %', p_field USING ERRCODE = '22023';
  END IF;

  WITH page_rows AS (
    SELECT
      v.id, v.slnoinpart, v.epic_number, v.applicant_full_name, v.applicant_full_name_l1,
      v.part_no, v.age, v.gender, v.education, v.profession,
      COALESCE(v.applicant_full_name, '') AS sort_name
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND (
        (v_field = 'education' AND (v.education IS NULL OR v.education = ''))
        OR (v_field = 'profession' AND (v.profession IS NULL OR v.profession = ''))
      )
      AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
      AND (
        v_search = ''
        OR COALESCE(v.applicant_full_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.applicant_full_name_l1, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.epic_number, '') ILIKE '%' || v_search || '%'
      )
      AND (
        p_cursor_id IS NULL
        OR COALESCE(v.applicant_full_name, '') > COALESCE(p_cursor_name, '')
        OR (COALESCE(v.applicant_full_name, '') = COALESCE(p_cursor_name, '') AND v.id > p_cursor_id)
      )
    ORDER BY COALESCE(v.applicant_full_name, '') ASC, v.id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) ORDER BY r.sort_name ASC, r.id ASC), '[]'::jsonb),
    (SELECT r2.sort_name FROM page_rows r2 ORDER BY r2.sort_name DESC, r2.id DESC LIMIT 1),
    (SELECT r2.id FROM page_rows r2 ORDER BY r2.sort_name DESC, r2.id DESC LIMIT 1)
  INTO v_items, v_last_n, v_last_id
  FROM page_rows r;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_cursor_name', v_last_n,
    'next_cursor_id', v_last_id
  );
END;
$$;

CREATE INDEX IF NOT EXISTS idx_summaries_tenant_family_house_fast
  ON public.voter_group_summaries (tenant_id, voter_count DESC, part_no ASC, item_key ASC)
  WHERE group_type = 'house_number' AND part_no <> 'ALL' AND voter_count >= 2;

-- 5e. Family Voting Groups with Keyset Cursor Pagination (Replaces 5-arg signature cleanly)
DROP FUNCTION IF EXISTS public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, INTEGER, INTEGER);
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

-- 5f. Mobile Recipients Keyset Cursor RPC (Send Message Optimization)
CREATE OR REPLACE FUNCTION public.get_tenant_mobile_voters_cursor(
  p_tenant_id   UUID,
  p_part_no     TEXT DEFAULT 'ALL',
  p_search      TEXT DEFAULT '',
  p_only_mobile BOOLEAN DEFAULT true,
  p_cursor_slno INTEGER DEFAULT NULL,
  p_cursor_id   UUID DEFAULT NULL,
  p_limit       INTEGER DEFAULT 50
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
  v_limit  INTEGER := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 100);
  v_items  JSONB;
  v_last_s INTEGER;
  v_last_id UUID;
BEGIN
  WITH page_rows AS (
    SELECT
      v.id, v.slnoinpart, v.epic_number, v.applicant_full_name, v.applicant_full_name_l1,
      v.part_no, v.mobile_number, v.favor_status, v.age, v.gender
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND (p_only_mobile IS NOT TRUE OR (v.mobile_number IS NOT NULL AND v.mobile_number <> ''))
      AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
      AND (
        v_search = ''
        OR COALESCE(v.applicant_full_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.applicant_full_name_l1, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.epic_number, '') ILIKE '%' || v_search || '%'
        OR COALESCE(v.mobile_number, '') ILIKE '%' || v_search || '%'
      )
      AND (
        p_cursor_id IS NULL
        OR COALESCE(v.slnoinpart, 2147483647) > COALESCE(p_cursor_slno, 2147483647)
        OR (COALESCE(v.slnoinpart, 2147483647) = COALESCE(p_cursor_slno, 2147483647) AND v.id > p_cursor_id)
      )
    ORDER BY COALESCE(v.slnoinpart, 2147483647) ASC, v.id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) ORDER BY COALESCE(r.slnoinpart, 2147483647) ASC, r.id ASC), '[]'::jsonb),
    (SELECT r2.slnoinpart FROM page_rows r2 ORDER BY COALESCE(r2.slnoinpart, 2147483647) DESC, r2.id DESC LIMIT 1),
    (SELECT r2.id FROM page_rows r2 ORDER BY COALESCE(r2.slnoinpart, 2147483647) DESC, r2.id DESC LIMIT 1)
  INTO v_items, v_last_s, v_last_id
  FROM page_rows r;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_cursor_slno', v_last_s,
    'next_cursor_id', v_last_id
  );
END;
$$;

-- 5g. Prabhag Problems Keyset Cursor RPC
CREATE OR REPLACE FUNCTION public.get_tenant_prabhag_problems_cursor(
  p_tenant_id         UUID,
  p_status            TEXT DEFAULT 'ALL',
  p_cursor_created_at TIMESTAMPTZ DEFAULT NULL,
  p_cursor_id         UUID DEFAULT NULL,
  p_limit             INTEGER DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_status TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_status), ''), 'ALL');
  v_limit  INTEGER := LEAST(GREATEST(COALESCE(p_limit, 30), 1), 100);
  v_items  JSONB;
  v_last_c TIMESTAMPTZ;
  v_last_i UUID;
BEGIN
  WITH page_rows AS (
    SELECT p.*
    FROM public.prabhag_problems p
    WHERE p.tenant_id = p_tenant_id
      AND (v_status IN ('ALL', 'All', 'all') OR p.status = v_status)
      AND (
        p_cursor_created_at IS NULL
        OR p.created_at < p_cursor_created_at
        OR (p.created_at = p_cursor_created_at AND p.id < p_cursor_id)
      )
    ORDER BY p.created_at DESC, p.id DESC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) ORDER BY r.created_at DESC, r.id DESC), '[]'::jsonb),
    (SELECT r2.created_at FROM page_rows r2 ORDER BY r2.created_at ASC, r2.id ASC LIMIT 1),
    (SELECT r2.id FROM page_rows r2 ORDER BY r2.created_at ASC, r2.id ASC LIMIT 1)
  INTO v_items, v_last_c, v_last_i
  FROM page_rows r;

  RETURN pg_catalog.jsonb_build_object(
    'items', v_items,
    'next_cursor_created_at', v_last_c,
    'next_cursor_id', v_last_i
  );
END;
$$;

-- ----------------------------------------------------------------------------
-- 6. Explicit Function ACLs (`authenticated` ONLY)
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.get_tenant_first_name_counts(UUID, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_first_name_counts_cursor(UUID, TEXT, BIGINT, BIGINT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_booth_voters_cursor(UUID, BOOLEAN, TEXT, TEXT, INTEGER, UUID, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_voters_missing_field_cursor(UUID, TEXT, TEXT, TEXT, TEXT, UUID, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_mobile_voters_cursor(UUID, TEXT, TEXT, BOOLEAN, INTEGER, UUID, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_tenant_prabhag_problems_cursor(UUID, TEXT, TIMESTAMPTZ, UUID, INTEGER) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.get_tenant_first_name_counts(UUID, TEXT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_first_name_counts_cursor(UUID, TEXT, BIGINT, BIGINT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_booth_voters_cursor(UUID, BOOLEAN, TEXT, TEXT, INTEGER, UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_voters_missing_field_cursor(UUID, TEXT, TEXT, TEXT, TEXT, UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_mobile_voters_cursor(UUID, TEXT, TEXT, BOOLEAN, INTEGER, UUID, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_prabhag_problems_cursor(UUID, TEXT, TIMESTAMPTZ, UUID, INTEGER) TO authenticated;

-- ----------------------------------------------------------------------------
-- 7. Backfill Precomputed `first_name` Summaries + `voter_booth_stats` Without Full Rebuild
-- ----------------------------------------------------------------------------
INSERT INTO public.voter_group_summaries (
  tenant_id, group_type, part_no, item_key, item_label, item_label_en, voter_count, updated_at
)
SELECT
  t.tenant_id,
  'first_name'::text,
  t.p_no,
  t.fn_mr,
  t.fn_mr,
  pg_catalog.max(t.fn_en COLLATE "C"),
  pg_catalog.count(*)::bigint,
  pg_catalog.now()
FROM (
  SELECT
    v.tenant_id,
    gt_part.p_no,
    pg_catalog.btrim(COALESCE(
      NULLIF(pg_catalog.btrim(v.applicant_first_name), ''),
      pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name, v.applicant_full_name_l1, '')), ' ', 1)
    )) AS fn_mr,
    NULLIF(pg_catalog.btrim(COALESCE(
      NULLIF(pg_catalog.btrim(v.applicant_first_name_l1), ''),
      pg_catalog.split_part(pg_catalog.btrim(COALESCE(v.applicant_full_name_l1, '')), ' ', 1)
    )), '') AS fn_en
  FROM public.voters v
  CROSS JOIN LATERAL (
    VALUES
      ('ALL'::text),
      (COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others'))
  ) AS gt_part(p_no)
) t
WHERE t.fn_mr <> ''
GROUP BY t.tenant_id, t.p_no, t.fn_mr
ON CONFLICT (tenant_id, group_type, part_no, item_key) DO UPDATE
  SET item_label_en = EXCLUDED.item_label_en,
      voter_count   = EXCLUDED.voter_count,
      updated_at    = EXCLUDED.updated_at;

INSERT INTO public.voter_booth_stats (tenant_id, part_no, total_voters, voted_count, updated_at)
SELECT
  v.tenant_id,
  COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') AS part_no,
  pg_catalog.count(*)::bigint,
  pg_catalog.count(CASE WHEN v.has_voted IS TRUE OR v.favor_status = 'voted' THEN 1 END)::bigint,
  pg_catalog.now()
FROM public.voters v
GROUP BY v.tenant_id, 2
ON CONFLICT (tenant_id, part_no) DO UPDATE
  SET total_voters = EXCLUDED.total_voters,
      voted_count  = EXCLUDED.voted_count,
      updated_at   = EXCLUDED.updated_at;

-- M7 Verification Summary
SELECT
  (SELECT pg_catalog.count(*) FROM public.voter_booth_stats WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid) AS precomputed_booths,
  (SELECT COALESCE(pg_catalog.sum(total_voters), 0) FROM public.voter_booth_stats WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid) AS booth_stats_total_voters,
  (SELECT pg_catalog.count(*) FROM public.voter_group_summaries WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid AND group_type = 'first_name' AND part_no = 'ALL') AS precomputed_first_names;

NOTIFY pgrst, 'reload schema';
