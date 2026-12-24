-- ============================================================================
-- Hierarchical Family-Wise Tree Builder & Precomputed Tables (Steps 1-6 + Edge Cases)
--
-- Implements the 6-step hierarchical family builder + 2 real-life fallback cases:
--   Step 1: Bucket voters by same Booth (part_no) + same Surname + same/compatible Place
--           (House No token normalization + Address match).
--   Step 2: Pick oldest unassigned person in bucket as [HEAD] (Level 1), preferring
--           living husband if oldest female points via HSBN to an unassigned male.
--           Match names using First Name + Surname (handling 3-word full name vs
--           2-word relation name).
--   Step 3: Attach Head's Wife (Level 1, HSBN).
--   Step 4: Attach Head's Children (Level 2, FTHR/MTHR/direct relation, age >= 15y younger).
--   Step 5 & 6: Recursively attach each Son/Daughter/Descendant's Spouse (Daughter-in-Law,
--           Grandson's Wife) and Children (Grandson, Granddaughter, Great-Grandchildren)
--           until no more matches remain, then continue to FAM-002, FAM-003...
--   Edge Case 1 (Father passed away): Widow (HSBN: Missing Father) becomes [HEAD];
--           children pointing FTHR to Missing Father attach as Sons/Daughters + expand downward.
--   Edge Case 2 (Both parents passed away): Eldest child (FTHR: Missing Father) becomes [HEAD];
--           siblings pointing FTHR to Missing Father attach as Brother/Sister + expand downward.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.voter_family_groups (
  tenant_id     UUID NOT NULL,
  family_key    TEXT NOT NULL,
  family_seq    INTEGER NOT NULL,
  family_code   TEXT NOT NULL,
  part_no       TEXT NOT NULL,
  surname       TEXT NOT NULL DEFAULT '',
  house_number  TEXT NOT NULL DEFAULT '',
  address       TEXT NOT NULL DEFAULT '',
  v_address     TEXT,
  v_address_l1  TEXT,
  head_voter_id UUID NOT NULL,
  member_count  INTEGER NOT NULL,
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  PRIMARY KEY (tenant_id, family_key)
);

CREATE TABLE IF NOT EXISTS public.voter_family_members (
  tenant_id       UUID NOT NULL,
  voter_id        UUID NOT NULL,
  family_key      TEXT NOT NULL,
  parent_voter_id UUID,
  tree_level      INTEGER NOT NULL,
  tree_order      INTEGER NOT NULL,
  role_key        TEXT NOT NULL,
  PRIMARY KEY (tenant_id, voter_id)
);

CREATE INDEX IF NOT EXISTS idx_vfg_tenant_browse
  ON public.voter_family_groups (tenant_id, member_count DESC, part_no ASC, family_key ASC);

CREATE INDEX IF NOT EXISTS idx_vfg_tenant_part_browse
  ON public.voter_family_groups (tenant_id, part_no, member_count DESC, family_key ASC);

CREATE INDEX IF NOT EXISTS idx_vfg_code_trgm
  ON public.voter_family_groups USING gin (family_code gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vfg_surname_trgm
  ON public.voter_family_groups USING gin (surname gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vfg_house_trgm
  ON public.voter_family_groups USING gin (house_number gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vfg_address_trgm
  ON public.voter_family_groups USING gin (address gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_vfm_family_order
  ON public.voter_family_members (tenant_id, family_key, tree_order ASC);

ALTER TABLE public.voter_family_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_family_members ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS vfg_select ON public.voter_family_groups;
CREATE POLICY vfg_select ON public.voter_family_groups FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

DROP POLICY IF EXISTS vfm_select ON public.voter_family_members;
CREATE POLICY vfm_select ON public.voter_family_members FOR SELECT TO authenticated
  USING (public.current_user_has_tenant_access(tenant_id));

GRANT SELECT ON public.voter_family_groups, public.voter_family_members TO authenticated;

-- Helper: tolerance of <= 1 character difference for >= 5-char tokens (e.g. Aravid/Aravind)
CREATE OR REPLACE FUNCTION public._fam_token_close(a TEXT, b TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
STRICT
SET search_path = ''
AS $$
DECLARE
  la INTEGER := pg_catalog.length(a);
  lb INTEGER := pg_catalog.length(b);
  i  INTEGER := 1;
  j  INTEGER := 1;
  diffs INTEGER := 0;
BEGIN
  IF a = b THEN RETURN TRUE; END IF;
  IF la < 5 OR lb < 5 OR pg_catalog.abs(la - lb) > 1 THEN RETURN FALSE; END IF;
  IF la = lb THEN
    WHILE i <= la LOOP
      IF pg_catalog.substr(a, i, 1) <> pg_catalog.substr(b, i, 1) THEN
        diffs := diffs + 1;
        IF diffs > 1 THEN RETURN FALSE; END IF;
      END IF;
      i := i + 1;
    END LOOP;
    RETURN TRUE;
  END IF;
  IF la < lb THEN
    RETURN public._fam_token_close(b, a);
  END IF;
  WHILE i <= la AND j <= lb LOOP
    IF pg_catalog.substr(a, i, 1) <> pg_catalog.substr(b, j, 1) THEN
      diffs := diffs + 1;
      IF diffs > 1 THEN RETURN FALSE; END IF;
      i := i + 1;
    ELSE
      i := i + 1;
      j := j + 1;
    END IF;
  END LOOP;
  RETURN TRUE;
END;
$$;

-- Helper: match relation (rf, rl) against person's (pf, pl)
CREATE OR REPLACE FUNCTION public._fam_name_matches(
  rf TEXT, rl TEXT, pf TEXT, pl TEXT
)
RETURNS BOOLEAN
LANGUAGE SQL
IMMUTABLE
SET search_path = ''
AS $$
  SELECT
    rf <> '' AND pf <> ''
    AND (rl = '' OR pl = '' OR rl = pl OR public._fam_token_close(rl, pl))
    AND (rf = pf OR public._fam_token_close(rf, pf));
$$;

-- Helper: build hierarchical family trees for one tenant using Steps 1-6 + Edge Cases
CREATE OR REPLACE FUNCTION public._rebuild_tenant_family_trees(p_tenant_id UUID)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
#variable_conflict use_column
DECLARE
  v_ps       RECORD;
  v_n        INTEGER;
  v_vids     UUID[];
  v_firsts   TEXT[];
  v_lasts    TEXT[];
  v_rfirsts  TEXT[];
  v_rlasts   TEXT[];
  v_rtypes   TEXT[];
  v_hraws    TEXT[];
  v_hnums    TEXT[];
  v_addrs    TEXT[];
  v_ages     INTEGER[];
  v_genders  TEXT[];
  v_slnos    BIGINT[];
  v_houses   TEXT[];
  v_vaddrs   TEXT[];
  v_vaddrs_l1 TEXT[];
  v_buckets  INTEGER[];
  v_bid      INTEGER;
  v_bfs_q    INTEGER[];
  v_qhead    INTEGER;
  v_qtail    INTEGER;
  v_u        INTEGER;
  v_w        INTEGER;
  v_same     BOOLEAN;
  v_assigned BOOLEAN[];
  v_role     TEXT[];
  v_level    INTEGER[];
  v_parent_idx INTEGER[];
  v_order_idx INTEGER[];
  v_order_len INTEGER;
  v_tree_q   INTEGER[];
  v_tqhead   INTEGER;
  v_tqtail   INTEGER;
  v_cand_idxs INTEGER[];
  v_h        INTEGER;
  v_p        INTEGER;
  v_c        INTEGER;
  v_k        INTEGER;
  v_m        INTEGER;
  v_srole    TEXT;
  v_crole    TEXT;
  v_fseq_local INTEGER := 0;
  v_fkey     TEXT;
  v_dfs_stack INTEGER[];
  v_dfs_top  INTEGER;
  v_dfs_cur  INTEGER;
  v_tree_ord INTEGER;
  v_family_cnt BIGINT := 0;
  v_num_a    BIGINT[];
  v_num_b    BIGINT[];
BEGIN
  IF p_tenant_id IS NULL THEN
    RAISE EXCEPTION 'p_tenant_id required';
  END IF;

  CREATE TEMP TABLE _fam_v (
    voter_id     UUID PRIMARY KEY,
    part_no      TEXT NOT NULL,
    surname      TEXT NOT NULL,
    first_name   TEXT NOT NULL,
    rel_first    TEXT NOT NULL,
    rel_last     TEXT NOT NULL,
    rel_type     TEXT NOT NULL,
    hraw         TEXT NOT NULL,
    hnums_sig    TEXT NOT NULL,
    addr_norm    TEXT NOT NULL,
    age          INTEGER,
    gender       TEXT NOT NULL,
    slno_num     BIGINT NOT NULL,
    house_number TEXT NOT NULL,
    v_address    TEXT NOT NULL,
    v_address_l1 TEXT NOT NULL
  ) ON COMMIT DROP;

  INSERT INTO _fam_v
  WITH base AS (
    SELECT
      v.id AS voter_id,
      COALESCE(NULLIF(pg_catalog.btrim(v.part_no), ''), 'Others') AS part_no,
      pg_catalog.string_to_array(
        public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.applicant_full_name_l1), ''), NULLIF(pg_catalog.btrim(v.applicant_full_name), ''), '')),
        ' '
      ) AS name_toks,
      public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.applicant_last_name_l1), ''), NULLIF(pg_catalog.btrim(v.applicant_last_name), ''), '')) AS explicit_last,
      pg_catalog.string_to_array(
        public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.relation_full_name_l1), ''), NULLIF(pg_catalog.btrim(v.relation_full_name), ''), '')),
        ' '
      ) AS rel_toks,
      pg_catalog.upper(pg_catalog.btrim(COALESCE(v.relation_type, ''))) AS rel_type,
      pg_catalog.btrim(COALESCE(v.house_number, '')) AS house_raw,
      public.norm_person_text(COALESCE(NULLIF(pg_catalog.btrim(v.v_address_l1), ''), NULLIF(pg_catalog.btrim(v.v_address), ''), '')) AS addr_norm,
      v.age,
      pg_catalog.upper(pg_catalog.substr(pg_catalog.btrim(COALESCE(v.gender, '')), 1, 1) COLLATE "C") AS gender,
      COALESCE(NULLIF(pg_catalog.regexp_replace(COALESCE(v.slnoinpart::text, ''), '\D', '', 'g'), '')::bigint, 999999999) AS slno_num,
      COALESCE(NULLIF(pg_catalog.btrim(v.v_address), ''), '') AS v_address,
      COALESCE(NULLIF(pg_catalog.btrim(v.v_address_l1), ''), '') AS v_address_l1
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.is_dead IS NOT TRUE
  )
  SELECT
    b.voter_id,
    b.part_no,
    COALESCE(
      NULLIF(b.name_toks[pg_catalog.array_length(b.name_toks, 1)], ''),
      b.explicit_last,
      ''
    ) AS surname,
    COALESCE(b.name_toks[1], '') AS first_name,
    COALESCE(b.rel_toks[1], '') AS rel_first,
    COALESCE(
      CASE WHEN pg_catalog.array_length(b.rel_toks, 1) >= 2 THEN b.rel_toks[pg_catalog.array_length(b.rel_toks, 1)] ELSE '' END,
      ''
    ) AS rel_last,
    b.rel_type,
    CASE
      WHEN pg_catalog.lower(b.house_raw) IN ('', '0', '00', 'na', 'n/a', 'nil', 'none', 'others', '-', '.') THEN ''
      ELSE pg_catalog.lower(pg_catalog.regexp_replace(b.house_raw, '\s+', ' ', 'g'))
    END AS hraw,
    COALESCE((
      SELECT pg_catalog.string_agg(d, ',' ORDER BY d::bigint)
      FROM (
        SELECT DISTINCT m[1] AS d
        FROM pg_catalog.regexp_matches(b.house_raw, '\d+', 'g') AS m
        WHERE pg_catalog.lower(b.house_raw) NOT IN ('', '0', '00', 'na', 'n/a', 'nil', 'none', 'others', '-', '.')
      ) t
    ), '') AS hnums_sig,
    b.addr_norm,
    b.age,
    b.gender,
    b.slno_num,
    b.house_raw,
    b.v_address,
    b.v_address_l1
  FROM base b;

  CREATE INDEX _idx_fam_v_ps ON _fam_v (part_no, surname);

  CREATE TEMP TABLE _fam_out_g (
    family_key    TEXT PRIMARY KEY,
    part_no       TEXT NOT NULL,
    surname       TEXT NOT NULL,
    house_number  TEXT NOT NULL,
    address       TEXT NOT NULL,
    v_address     TEXT NOT NULL,
    v_address_l1  TEXT NOT NULL,
    head_voter_id UUID NOT NULL,
    member_count  INTEGER NOT NULL
  ) ON COMMIT DROP;

  CREATE TEMP TABLE _fam_out_m (
    voter_id        UUID PRIMARY KEY,
    family_key      TEXT NOT NULL,
    parent_voter_id UUID,
    tree_level      INTEGER NOT NULL,
    tree_order      INTEGER NOT NULL,
    role_key        TEXT NOT NULL
  ) ON COMMIT DROP;

  FOR v_ps IN
    SELECT f.part_no, f.surname
    FROM _fam_v f
    WHERE f.surname <> ''
    GROUP BY f.part_no, f.surname
    HAVING pg_catalog.count(*) >= 2
  LOOP
    SELECT
      pg_catalog.array_agg(f.voter_id ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.first_name ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.surname ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.rel_first ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.rel_last ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.rel_type ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.hraw ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.hnums_sig ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.addr_norm ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.age ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.gender ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.slno_num ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.house_number ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.v_address ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC),
      pg_catalog.array_agg(f.v_address_l1 ORDER BY f.age DESC NULLS LAST, (f.gender = 'M') DESC, f.slno_num ASC, f.voter_id ASC)
    INTO
      v_vids, v_firsts, v_lasts, v_rfirsts, v_rlasts, v_rtypes,
      v_hraws, v_hnums, v_addrs, v_ages, v_genders, v_slnos,
      v_houses, v_vaddrs, v_vaddrs_l1
    FROM _fam_v f
    WHERE f.part_no = v_ps.part_no AND f.surname = v_ps.surname;

    v_n := pg_catalog.array_length(v_vids, 1);
    IF v_n IS NULL OR v_n < 2 THEN CONTINUE; END IF;

    -- Step 1: Partition (part_no, surname) into connected place buckets
    v_buckets := pg_catalog.array_fill(0, ARRAY[v_n]);
    v_bid := 0;

    FOR i IN 1..v_n LOOP
      IF v_buckets[i] <> 0 THEN CONTINUE; END IF;
      v_bid := v_bid + 1;
      v_buckets[i] := v_bid;
      v_bfs_q := ARRAY[i];
      v_qhead := 1;
      v_qtail := 1;

      WHILE v_qhead <= v_qtail LOOP
        v_u := v_bfs_q[v_qhead];
        v_qhead := v_qhead + 1;

        FOR v_w IN 1..v_n LOOP
          IF v_buckets[v_w] <> 0 THEN CONTINUE; END IF;
          v_same := FALSE;

          IF v_hraws[v_u] <> '' AND v_hraws[v_w] <> '' THEN
            IF v_hraws[v_u] = v_hraws[v_w] AND (
              v_addrs[v_u] = '' OR v_addrs[v_w] = ''
              OR pg_catalog.left(v_addrs[v_u], 24) = pg_catalog.left(v_addrs[v_w], 24)
            ) THEN
              v_same := TRUE;
            ELSIF v_hnums[v_u] <> '' AND v_hnums[v_w] <> '' THEN
              v_num_a := pg_catalog.string_to_array(v_hnums[v_u], ',')::bigint[];
              v_num_b := pg_catalog.string_to_array(v_hnums[v_w], ',')::bigint[];
              IF v_num_a <@ v_num_b OR v_num_b <@ v_num_a THEN
                v_same := TRUE;
              END IF;
            END IF;
          ELSE
            -- At least one voter has no house number: match by exact address or direct relation link
            IF v_addrs[v_u] <> '' AND v_addrs[v_w] <> '' AND v_addrs[v_u] = v_addrs[v_w] THEN
              v_same := TRUE;
            ELSIF public._fam_name_matches(v_rfirsts[v_u], v_rlasts[v_u], v_firsts[v_w], v_lasts[v_w])
               OR public._fam_name_matches(v_rfirsts[v_w], v_rlasts[v_w], v_firsts[v_u], v_lasts[v_u]) THEN
              v_same := TRUE;
            ELSIF v_rfirsts[v_u] <> '' AND v_rfirsts[v_u] = v_rfirsts[v_w] AND v_rlasts[v_u] = v_rlasts[v_w] THEN
              v_same := TRUE;
            END IF;
          END IF;

          IF v_same THEN
            v_buckets[v_w] := v_bid;
            v_qtail := v_qtail + 1;
            v_bfs_q := pg_catalog.array_append(v_bfs_q, v_w);
          END IF;
        END LOOP;
      END LOOP;
    END LOOP;

    -- Steps 2-6 inside each place bucket
    v_assigned := pg_catalog.array_fill(FALSE, ARRAY[v_n]);

    FOR b IN 1..v_bid LOOP
      SELECT pg_catalog.array_agg(idx ORDER BY idx)
      INTO v_cand_idxs
      FROM pg_catalog.generate_subscripts(v_vids, 1) AS idx
      WHERE v_buckets[idx] = b;

      IF v_cand_idxs IS NULL OR pg_catalog.array_length(v_cand_idxs, 1) < 2 THEN
        CONTINUE;
      END IF;

      FOR v_k IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
        v_h := v_cand_idxs[v_k];
        IF v_assigned[v_h] THEN CONTINUE; END IF;

        -- Prefer living husband if oldest unassigned voter is female pointing HSBN to an unassigned male
        IF v_genders[v_h] = 'F' AND v_rtypes[v_h] = 'HSBN' AND v_rfirsts[v_h] <> '' THEN
          FOR v_m IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
            v_c := v_cand_idxs[v_m];
            IF NOT v_assigned[v_c] AND v_genders[v_c] = 'M'
               AND public._fam_name_matches(v_rfirsts[v_h], v_rlasts[v_h], v_firsts[v_c], v_lasts[v_c]) THEN
              v_h := v_c;
              EXIT;
            END IF;
          END LOOP;
        END IF;

        v_role := pg_catalog.array_fill(''::text, ARRAY[v_n]);
        v_level := pg_catalog.array_fill(0, ARRAY[v_n]);
        v_parent_idx := pg_catalog.array_fill(0, ARRAY[v_n]);

        v_assigned[v_h] := TRUE;
        v_role[v_h] := 'head';
        v_level[v_h] := 1;
        v_parent_idx[v_h] := 0;

        v_order_idx := ARRAY[v_h];
        v_order_len := 1;
        v_tree_q := ARRAY[v_h];
        v_tqhead := 1;
        v_tqtail := 1;

        -- Real-Life Case 1: Oldest father passed away -> widow is Head, children point FTHR to missing husband
        IF v_genders[v_h] = 'F' AND v_rtypes[v_h] = 'HSBN' AND v_rfirsts[v_h] <> '' THEN
          FOR v_m IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
            v_c := v_cand_idxs[v_m];
            IF v_assigned[v_c] THEN CONTINUE; END IF;
            IF v_rtypes[v_c] IN ('FTHR', 'OTHER', '')
               AND v_rfirsts[v_c] <> ''
               AND public._fam_name_matches(v_rfirsts[v_c], v_rlasts[v_c], v_rfirsts[v_h], v_rlasts[v_h])
               AND (v_ages[v_h] IS NULL OR v_ages[v_c] IS NULL OR (v_ages[v_h] - v_ages[v_c]) >= 15) THEN
              v_assigned[v_c] := TRUE;
              v_role[v_c] := CASE WHEN v_genders[v_c] = 'F' THEN 'daughter' ELSE 'son' END;
              v_level[v_c] := 2;
              v_parent_idx[v_c] := v_h;
              v_order_idx := pg_catalog.array_append(v_order_idx, v_c);
              v_order_len := v_order_len + 1;
              v_tree_q := pg_catalog.array_append(v_tree_q, v_c);
              v_tqtail := v_tqtail + 1;
            END IF;
          END LOOP;
        END IF;

        -- Real-Life Case 2: Both parents passed away -> eldest child is Head, siblings share missing FTHR/MTHR
        IF v_rtypes[v_h] IN ('FTHR', 'MTHR') AND v_rfirsts[v_h] <> '' THEN
          FOR v_m IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
            v_c := v_cand_idxs[v_m];
            IF v_assigned[v_c] THEN CONTINUE; END IF;
            IF v_rtypes[v_c] = v_rtypes[v_h]
               AND v_rfirsts[v_c] <> ''
               AND public._fam_name_matches(v_rfirsts[v_c], v_rlasts[v_c], v_rfirsts[v_h], v_rlasts[v_h]) THEN
              v_assigned[v_c] := TRUE;
              v_role[v_c] := CASE WHEN v_genders[v_c] = 'F' THEN 'sister' ELSE 'brother' END;
              v_level[v_c] := 1;
              v_parent_idx[v_c] := v_h;
              v_order_idx := pg_catalog.array_append(v_order_idx, v_c);
              v_order_len := v_order_len + 1;
              v_tree_q := pg_catalog.array_append(v_tree_q, v_c);
              v_tqtail := v_tqtail + 1;
            END IF;
          END LOOP;
        END IF;

        -- Steps 3, 4, 5, 6: Expand spouses and descendants recursively downward
        WHILE v_tqhead <= v_tqtail LOOP
          v_p := v_tree_q[v_tqhead];
          v_tqhead := v_tqhead + 1;

          -- Spouse (Wife / Daughter-in-Law / Sister-in-Law / Grandson's Wife)
          IF v_genders[v_p] = 'M' THEN
            FOR v_m IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
              v_c := v_cand_idxs[v_m];
              IF v_assigned[v_c] THEN CONTINUE; END IF;
              IF v_genders[v_c] = 'F'
                 AND v_rtypes[v_c] IN ('HSBN', 'WIFE')
                 AND public._fam_name_matches(v_rfirsts[v_c], v_rlasts[v_c], v_firsts[v_p], v_lasts[v_p]) THEN
                v_srole := CASE v_role[v_p]
                  WHEN 'head' THEN 'wife'
                  WHEN 'son' THEN 'daughter_in_law'
                  WHEN 'brother' THEN 'sister_in_law'
                  WHEN 'grandson' THEN 'granddaughter_in_law'
                  ELSE 'wife'
                END;
                v_assigned[v_c] := TRUE;
                v_role[v_c] := v_srole;
                v_level[v_c] := v_level[v_p];
                v_parent_idx[v_c] := v_p;
                v_order_idx := pg_catalog.array_append(v_order_idx, v_c);
                v_order_len := v_order_len + 1;
                v_tree_q := pg_catalog.array_append(v_tree_q, v_c);
                v_tqtail := v_tqtail + 1;
              END IF;
            END LOOP;
          END IF;

          -- Children (Sons / Daughters / Grandchildren / Nephews / Great-Grandchildren)
          FOR v_m IN 1..pg_catalog.array_length(v_cand_idxs, 1) LOOP
            v_c := v_cand_idxs[v_m];
            IF v_assigned[v_c] THEN CONTINUE; END IF;
            IF v_rtypes[v_c] IN ('FTHR', 'MTHR', 'OTHER', '')
               AND public._fam_name_matches(v_rfirsts[v_c], v_rlasts[v_c], v_firsts[v_p], v_lasts[v_p])
               AND NOT (v_rtypes[v_c] = 'FTHR' AND v_genders[v_p] <> 'M')
               AND NOT (v_rtypes[v_c] = 'MTHR' AND v_genders[v_p] <> 'F')
               AND (v_ages[v_p] IS NULL OR v_ages[v_c] IS NULL OR (v_ages[v_p] - v_ages[v_c]) >= 15) THEN
              v_crole := CASE
                WHEN v_role[v_p] IN ('head', 'wife') THEN
                  CASE WHEN v_genders[v_c] = 'F' THEN 'daughter' ELSE 'son' END
                WHEN v_role[v_p] IN ('son', 'daughter_in_law') THEN
                  CASE WHEN v_genders[v_c] = 'F' THEN 'granddaughter' ELSE 'grandson' END
                WHEN v_role[v_p] IN ('brother', 'sister_in_law') THEN
                  CASE WHEN v_genders[v_c] = 'F' THEN 'niece' ELSE 'nephew' END
                WHEN v_role[v_p] IN ('grandson', 'granddaughter_in_law') THEN
                  CASE WHEN v_genders[v_c] = 'F' THEN 'great_granddaughter' ELSE 'great_grandson' END
                ELSE
                  CASE WHEN v_genders[v_c] = 'F' THEN 'daughter' ELSE 'son' END
              END;
              v_assigned[v_c] := TRUE;
              v_role[v_c] := v_crole;
              v_level[v_c] := v_level[v_p] + 1;
              v_parent_idx[v_c] := v_p;
              v_order_idx := pg_catalog.array_append(v_order_idx, v_c);
              v_order_len := v_order_len + 1;
              v_tree_q := pg_catalog.array_append(v_tree_q, v_c);
              v_tqtail := v_tqtail + 1;
            END IF;
          END LOOP;
        END LOOP;

        IF v_order_len < 2 THEN
          CONTINUE;
        END IF;

        v_fseq_local := v_fseq_local + 1;
        v_fkey := v_ps.part_no || '::' || v_ps.surname || '::' || v_fseq_local::text;

        INSERT INTO _fam_out_g (
          family_key, part_no, surname, house_number, address, v_address, v_address_l1,
          head_voter_id, member_count
        ) VALUES (
          v_fkey,
          v_ps.part_no,
          v_ps.surname,
          COALESCE(NULLIF(v_houses[v_h], ''), '-'),
          COALESCE(NULLIF(v_vaddrs[v_h], ''), v_vaddrs_l1[v_h], ''),
          v_vaddrs[v_h],
          v_vaddrs_l1[v_h],
          v_vids[v_h],
          v_order_len
        );

        -- Compute DFS Preorder for clean hierarchical rendering:
        --   Head -> Head's Spouse -> Children (+ Subtrees) -> Siblings (+ Subtrees)
        v_dfs_stack := ARRAY[v_h];
        v_dfs_top := 1;
        v_tree_ord := 0;

        WHILE v_dfs_top >= 1 LOOP
          v_dfs_cur := v_dfs_stack[v_dfs_top];
          v_dfs_top := v_dfs_top - 1;
          v_tree_ord := v_tree_ord + 1;

          INSERT INTO _fam_out_m (
            voter_id, family_key, parent_voter_id, tree_level, tree_order, role_key
          ) VALUES (
            v_vids[v_dfs_cur],
            v_fkey,
            CASE WHEN v_parent_idx[v_dfs_cur] > 0 THEN v_vids[v_parent_idx[v_dfs_cur]] ELSE NULL END,
            v_level[v_dfs_cur],
            v_tree_ord,
            v_role[v_dfs_cur]
          );

          -- Push children onto stack in reverse desired order so LIFO pops:
          --   1. spouse first, 2. children oldest->youngest, 3. siblings oldest->youngest
          FOR v_m IN
            SELECT idx
            FROM pg_catalog.unnest(v_order_idx) AS idx
            WHERE v_parent_idx[idx] = v_dfs_cur
            ORDER BY
              CASE
                WHEN v_role[idx] IN ('wife', 'daughter_in_law', 'sister_in_law', 'granddaughter_in_law') THEN 3
                WHEN v_role[idx] IN ('brother', 'sister') THEN 1
                ELSE 2
              END ASC,
              v_ages[idx] ASC NULLS FIRST,
              v_slnos[idx] DESC
          LOOP
            v_dfs_top := v_dfs_top + 1;
            IF v_dfs_top <= pg_catalog.array_length(v_dfs_stack, 1) THEN
              v_dfs_stack[v_dfs_top] := v_m;
            ELSE
              v_dfs_stack := pg_catalog.array_append(v_dfs_stack, v_m);
            END IF;
          END LOOP;
        END LOOP;
      END LOOP;
    END LOOP;
  END LOOP;

  DELETE FROM public.voter_family_members WHERE tenant_id = p_tenant_id;
  DELETE FROM public.voter_family_groups WHERE tenant_id = p_tenant_id;

  INSERT INTO public.voter_family_groups (
    tenant_id, family_key, family_seq, family_code,
    part_no, surname, house_number, address, v_address, v_address_l1,
    head_voter_id, member_count, updated_at
  )
  SELECT
    p_tenant_id,
    g.family_key,
    rn,
    'FAM-' || pg_catalog.lpad(rn::text, 3, '0'),
    g.part_no,
    g.surname,
    g.house_number,
    g.address,
    g.v_address,
    g.v_address_l1,
    g.head_voter_id,
    g.member_count,
    pg_catalog.now()
  FROM (
    SELECT
      og.*,
      pg_catalog.row_number() OVER (
        ORDER BY og.member_count DESC, og.part_no ASC, og.family_key ASC
      ) AS rn
    FROM _fam_out_g og
  ) g;
  GET DIAGNOSTICS v_family_cnt = ROW_COUNT;

  INSERT INTO public.voter_family_members (
    tenant_id, voter_id, family_key, parent_voter_id, tree_level, tree_order, role_key
  )
  SELECT
    p_tenant_id, m.voter_id, m.family_key, m.parent_voter_id, m.tree_level, m.tree_order, m.role_key
  FROM _fam_out_m m;

  RETURN v_family_cnt;
END;
$$;

REVOKE ALL ON FUNCTION public._rebuild_tenant_family_trees(UUID) FROM PUBLIC, anon, authenticated, service_role;

-- Wire _rebuild_tenant_family_trees into _refresh_tenant_summaries_core so future
-- data imports automatically rebuild FAM-001... trees.
DO $$
DECLARE
  v_src TEXT;
  v_patched TEXT;
BEGIN
  v_src := pg_catalog.pg_get_functiondef('public._refresh_tenant_summaries_core(uuid)'::regprocedure);
  IF pg_catalog.strpos(v_src, '_rebuild_tenant_family_trees') = 0 THEN
    v_patched := pg_catalog.replace(
      v_src,
      'DELETE FROM public._internal_rebuild_locks WHERE tenant_id = p_tenant_id;',
      'PERFORM public._rebuild_tenant_family_trees(p_tenant_id);' || E'\n  DELETE FROM public._internal_rebuild_locks WHERE tenant_id = p_tenant_id;'
    );
    IF v_patched <> v_src THEN
      EXECUTE v_patched;
    END IF;
  END IF;
END;
$$;

-- Upgrade `get_tenant_family_voting_groups` to serve precomputed hierarchical trees sub-10ms
-- while reading live `has_voted` / survey fields from `public.voters`.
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
      SELECT g.*
      FROM public.voter_family_groups g
      WHERE g.tenant_id = p_tenant_id
        AND (v_part IN ('ALL', 'all') OR g.part_no = v_part)
        AND (
          p_cursor_total IS NULL
          OR g.member_count < p_cursor_total
          OR (
            g.member_count = p_cursor_total
            AND (
              g.part_no > COALESCE(p_cursor_part, '')
              OR (g.part_no = COALESCE(p_cursor_part, '') AND g.family_key > COALESCE(p_cursor_house, ''))
            )
          )
        )
      ORDER BY g.member_count DESC, g.part_no ASC, g.family_key ASC
      LIMIT v_limit
    ),
    families AS (
      SELECT
        fk.family_key,
        fk.family_code,
        fk.part_no,
        fk.surname,
        fk.house_number,
        fk.v_address,
        fk.v_address_l1,
        fk.member_count::bigint AS total_members,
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
            'part_no', v.part_no,
            'house_number', v.house_number,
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
            'has_voted', (v.has_voted IS TRUE OR v.favor_status = 'voted'),
            'family_code', fk.family_code,
            'parent_voter_id', fm.parent_voter_id,
            'tree_level', fm.tree_level,
            'tree_order', fm.tree_order,
            'role_key', fm.role_key
          )
          ORDER BY fm.tree_order ASC, v.slnoinpart ASC NULLS LAST
        ) AS members
      FROM family_keys fk
      JOIN public.voter_family_members fm
        ON fm.tenant_id = p_tenant_id
       AND fm.family_key = fk.family_key
      JOIN public.voters v
        ON v.id = fm.voter_id
       AND v.tenant_id = p_tenant_id
      GROUP BY
        fk.family_key, fk.family_code, fk.part_no, fk.surname,
        fk.house_number, fk.v_address, fk.v_address_l1, fk.member_count
    )
    SELECT COALESCE(
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'group_key', f.family_key,
          'family_code', f.family_code,
          'part_no', f.part_no,
          'surname', f.surname,
          'house_number', f.house_number,
          'address', COALESCE(NULLIF(f.v_address, ''), f.v_address_l1, ''),
          'v_address', f.v_address,
          'v_address_l1', f.v_address_l1,
          'total_members', f.total_members,
          'voted_members', f.voted_members,
          'members', f.members
        )
        ORDER BY f.total_members DESC, f.part_no ASC, f.family_key ASC
      ),
      '[]'::jsonb
    )
    INTO v_groups
    FROM families f;
  ELSE
    WITH meta_hits AS (
      SELECT g.family_key
      FROM public.voter_family_groups g
      WHERE g.tenant_id = p_tenant_id
        AND (v_part IN ('ALL', 'all') OR g.part_no = v_part)
        AND (
          g.family_code ILIKE '%' || v_search || '%'
          OR g.house_number ILIKE '%' || v_search || '%'
          OR g.surname ILIKE '%' || v_search || '%'
          OR g.address ILIKE '%' || v_search || '%'
        )
      LIMIT 120
    ),
    voter_hits AS (
      SELECT fm.family_key
      FROM public.voters v
      JOIN public.voter_family_members fm
        ON fm.tenant_id = p_tenant_id
       AND fm.voter_id = v.id
      WHERE v.tenant_id = p_tenant_id
        AND v.is_dead IS NOT TRUE
        AND (v_part IN ('ALL', 'all') OR v.part_no = v_part)
        AND (
          v.applicant_full_name ILIKE '%' || v_search || '%'
          OR v.applicant_full_name_l1 ILIKE '%' || v_search || '%'
          OR v.epic_number ILIKE '%' || v_search || '%'
          OR v.relation_full_name ILIKE '%' || v_search || '%'
          OR v.relation_full_name_l1 ILIKE '%' || v_search || '%'
        )
      LIMIT 180
    ),
    matched_keys AS (
      SELECT family_key FROM meta_hits
      UNION
      SELECT family_key FROM voter_hits
    ),
    family_keys AS MATERIALIZED (
      SELECT g.*
      FROM matched_keys mk
      JOIN public.voter_family_groups g
        ON g.tenant_id = p_tenant_id
       AND g.family_key = mk.family_key
      WHERE (
          p_cursor_total IS NULL
          OR g.member_count < p_cursor_total
          OR (
            g.member_count = p_cursor_total
            AND (
              g.part_no > COALESCE(p_cursor_part, '')
              OR (g.part_no = COALESCE(p_cursor_part, '') AND g.family_key > COALESCE(p_cursor_house, ''))
            )
          )
        )
      ORDER BY g.member_count DESC, g.part_no ASC, g.family_key ASC
      LIMIT v_limit
    ),
    families AS (
      SELECT
        fk.family_key,
        fk.family_code,
        fk.part_no,
        fk.surname,
        fk.house_number,
        fk.v_address,
        fk.v_address_l1,
        fk.member_count::bigint AS total_members,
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
            'part_no', v.part_no,
            'house_number', v.house_number,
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
            'has_voted', (v.has_voted IS TRUE OR v.favor_status = 'voted'),
            'family_code', fk.family_code,
            'parent_voter_id', fm.parent_voter_id,
            'tree_level', fm.tree_level,
            'tree_order', fm.tree_order,
            'role_key', fm.role_key
          )
          ORDER BY fm.tree_order ASC, v.slnoinpart ASC NULLS LAST
        ) AS members
      FROM family_keys fk
      JOIN public.voter_family_members fm
        ON fm.tenant_id = p_tenant_id
       AND fm.family_key = fk.family_key
      JOIN public.voters v
        ON v.id = fm.voter_id
       AND v.tenant_id = p_tenant_id
      GROUP BY
        fk.family_key, fk.family_code, fk.part_no, fk.surname,
        fk.house_number, fk.v_address, fk.v_address_l1, fk.member_count
    )
    SELECT COALESCE(
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'group_key', f.family_key,
          'family_code', f.family_code,
          'part_no', f.part_no,
          'surname', f.surname,
          'house_number', f.house_number,
          'address', COALESCE(NULLIF(f.v_address, ''), f.v_address_l1, ''),
          'v_address', f.v_address,
          'v_address_l1', f.v_address_l1,
          'total_members', f.total_members,
          'voted_members', f.voted_members,
          'members', f.members
        )
        ORDER BY f.total_members DESC, f.part_no ASC, f.family_key ASC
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
    'next_cursor_house', CASE WHEN v_last_obj IS NOT NULL THEN v_last_obj->>'group_key' ELSE NULL END
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_tenant_family_voting_groups(UUID, TEXT, TEXT, BIGINT, TEXT, TEXT, INTEGER) TO authenticated;

-- Fast lookup RPC returning the complete precomputed family tree for a single voter profile
CREATE OR REPLACE FUNCTION public.get_voter_family_tree(
  p_tenant_id UUID,
  p_voter_id  UUID
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_fkey TEXT;
  v_res  JSONB;
BEGIN
  SELECT fm.family_key
  INTO v_fkey
  FROM public.voter_family_members fm
  WHERE fm.tenant_id = p_tenant_id
    AND fm.voter_id = p_voter_id;

  IF v_fkey IS NULL THEN
    RETURN pg_catalog.jsonb_build_object('family_code', NULL, 'members', '[]'::jsonb);
  END IF;

  SELECT pg_catalog.jsonb_build_object(
    'family_key', g.family_key,
    'family_code', g.family_code,
    'part_no', g.part_no,
    'surname', g.surname,
    'members', COALESCE((
      SELECT pg_catalog.jsonb_agg(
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
          'part_no', v.part_no,
          'house_number', v.house_number,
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
          'has_voted', (v.has_voted IS TRUE OR v.favor_status = 'voted'),
          'family_code', g.family_code,
          'parent_voter_id', fm.parent_voter_id,
          'tree_level', fm.tree_level,
          'tree_order', fm.tree_order,
          'role_key', fm.role_key
        )
        ORDER BY fm.tree_order ASC, v.slnoinpart ASC NULLS LAST
      )
      FROM public.voter_family_members fm
      JOIN public.voters v
        ON v.id = fm.voter_id
       AND v.tenant_id = p_tenant_id
      WHERE fm.tenant_id = p_tenant_id
        AND fm.family_key = v_fkey
    ), '[]'::jsonb)
  )
  INTO v_res
  FROM public.voter_family_groups g
  WHERE g.tenant_id = p_tenant_id
    AND g.family_key = v_fkey;

  RETURN COALESCE(v_res, pg_catalog.jsonb_build_object('family_code', NULL, 'members', '[]'::jsonb));
END;
$$;

REVOKE ALL ON FUNCTION public.get_voter_family_tree(UUID, UUID) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_voter_family_tree(UUID, UUID) TO authenticated;

-- Immediately build family trees for the active default tenant
SELECT public._rebuild_tenant_family_trees('00000000-0000-4000-8000-000000000001'::uuid) AS rebuilt_families;

NOTIFY pgrst, 'reload schema';

