-- ============================================================================
-- High-speed pg_trgm search indexes & name-order index for public.voters
-- Safe & idempotent: speeds up ILIKE searches and Name-Wise directory
-- queries from ~8s (timeout risk on 64k+ rows) to <200ms.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Nagarsevak-Managment Phase 9A RLS Optimization:
-- Evaluates authorized tenant IDs once per query via hashed SubPlan/InitPlan
-- instead of executing a SECURITY DEFINER function for every scanned voter row.
CREATE OR REPLACE FUNCTION public.get_authorized_tenants()
RETURNS SETOF UUID
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT t.id
  FROM public.tenants t
  WHERE t.status = 'active'
    AND (
      public.is_super_admin()
      OR EXISTS (
        SELECT 1
        FROM public.tenant_memberships m
        WHERE m.tenant_id = t.id
          AND m.user_id = (SELECT auth.uid())
          AND m.status = 'active'
      )
    );
$$;

REVOKE ALL ON FUNCTION public.get_authorized_tenants() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_authorized_tenants() TO authenticated;

DROP POLICY IF EXISTS voters_select ON public.voters;
CREATE POLICY voters_select ON public.voters FOR SELECT TO authenticated
  USING (tenant_id IN (SELECT public.get_authorized_tenants()));

-- Fast Name-Wise sorted directory pagination
CREATE INDEX IF NOT EXISTS idx_voters_tenant_fullname_id
  ON public.voters (tenant_id, applicant_full_name ASC NULLS LAST, id ASC);

-- Fast substring ILIKE search (trigram GIN indexes)
CREATE INDEX IF NOT EXISTS idx_voters_fullname_trgm
  ON public.voters USING GIN (applicant_full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_fullname_l1_trgm
  ON public.voters USING GIN (applicant_full_name_l1 gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_relname_trgm
  ON public.voters USING GIN (relation_full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_epic_trgm
  ON public.voters USING GIN (epic_number gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_mobile_trgm
  ON public.voters USING GIN (mobile_number gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_house_trgm
  ON public.voters USING GIN (house_number gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_trgm
  ON public.voters USING GIN (v_address gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_l1_trgm
  ON public.voters USING GIN (v_address_l1 gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_first_name_trgm
  ON public.voters USING GIN (applicant_first_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_last_name_trgm
  ON public.voters USING GIN (applicant_last_name gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_voters_tenant_favor_nonempty
  ON public.voters (tenant_id, favor_status)
  WHERE favor_status IS NOT NULL AND favor_status <> '';

-- Fast tenant-scoped favour breakdown avoiding OR-branch full table scans
CREATE OR REPLACE FUNCTION public.get_tenant_favour_counts(
  p_tenant_id UUID,
  p_part_no   TEXT DEFAULT 'ALL'
)
RETURNS TABLE (
  favor_status TEXT,
  voter_count  BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_part TEXT := COALESCE(NULLIF(pg_catalog.btrim(p_part_no), ''), 'ALL');
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Unauthorized tenant access' USING ERRCODE = '42501';
  END IF;

  IF v_part IN ('ALL', 'all') THEN
    RETURN QUERY
    SELECT
      COALESCE(NULLIF(pg_catalog.btrim(v.favor_status), ''), 'Unassigned') AS favor_status,
      pg_catalog.count(*)::bigint AS voter_count
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
    GROUP BY 1
    ORDER BY voter_count DESC, favor_status ASC;
  ELSE
    RETURN QUERY
    SELECT
      COALESCE(NULLIF(pg_catalog.btrim(v.favor_status), ''), 'Unassigned') AS favor_status,
      pg_catalog.count(*)::bigint AS voter_count
    FROM public.voters v
    WHERE v.tenant_id = p_tenant_id
      AND v.part_no = v_part
    GROUP BY 1
    ORDER BY voter_count DESC, favor_status ASC;
  END IF;
END;
$$;

ANALYZE public.voters;

