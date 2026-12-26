-- ============================================================================
-- Migration: 20261225_10_storage_db_and_edits.sql
-- Purpose:
--   Store full voter rolls as a single compressed SQLite file (.db.gz) per
--   tenant in Supabase Storage (`tenant-voter-dbs`), keeping Postgres database
--   size minimal (<20 MB) with only a lightweight `voter_edits` delta table for
--   live multi-device edits and voting status updates.
-- ============================================================================

-- 1. Private Supabase Storage bucket for per-tenant voter SQLite files
INSERT INTO storage.buckets (id, name, public)
VALUES ('tenant-voter-dbs', 'tenant-voter-dbs', false)
ON CONFLICT (id) DO NOTHING;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects'
      AND policyname = 'Tenant members can read tenant voter dbs'
  ) THEN
    CREATE POLICY "Tenant members can read tenant voter dbs"
      ON storage.objects
      FOR SELECT
      TO authenticated
      USING (
        bucket_id = 'tenant-voter-dbs'
        AND (
          public.is_super_admin()
          OR EXISTS (
            SELECT 1
            FROM public.tenant_memberships tm
            WHERE tm.user_id = auth.uid()
              AND tm.status = 'active'
              AND tm.tenant_id::text = (storage.foldername(name))[1]
          )
        )
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage' AND tablename = 'objects'
      AND policyname = 'Tenant admins can manage tenant voter dbs'
  ) THEN
    CREATE POLICY "Tenant admins can manage tenant voter dbs"
      ON storage.objects
      FOR ALL
      TO authenticated
      USING (
        bucket_id = 'tenant-voter-dbs'
        AND (
          public.is_super_admin()
          OR EXISTS (
            SELECT 1
            FROM public.tenant_memberships tm
            WHERE tm.user_id = auth.uid()
              AND tm.status = 'active'
              AND tm.role = 'TENANT_ADMIN'
              AND tm.tenant_id::text = (storage.foldername(name))[1]
          )
        )
      )
      WITH CHECK (
        bucket_id = 'tenant-voter-dbs'
        AND (
          public.is_super_admin()
          OR EXISTS (
            SELECT 1
            FROM public.tenant_memberships tm
            WHERE tm.user_id = auth.uid()
              AND tm.status = 'active'
              AND tm.role = 'TENANT_ADMIN'
              AND tm.tenant_id::text = (storage.foldername(name))[1]
          )
        )
      );
  END IF;
END $$;

-- 2. Lightweight delta table storing ONLY modified/voted/added/deleted voters
CREATE TABLE IF NOT EXISTS public.voter_edits (
  tenant_id   UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  voter_id    TEXT NOT NULL,
  op_type     TEXT NOT NULL DEFAULT 'upsert' CHECK (op_type IN ('upsert', 'delete')),
  patch       JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  updated_by  UUID,
  PRIMARY KEY (tenant_id, voter_id)
);

CREATE INDEX IF NOT EXISTS idx_voter_edits_tenant_updated_id
  ON public.voter_edits (tenant_id, updated_at, voter_id);

ALTER TABLE public.voter_edits ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.voter_edits TO authenticated;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'voter_edits'
      AND policyname = 'Tenant members can read voter_edits'
  ) THEN
    CREATE POLICY "Tenant members can read voter_edits"
      ON public.voter_edits
      FOR SELECT
      TO authenticated
      USING (public.current_user_has_tenant_access(tenant_id));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'voter_edits'
      AND policyname = 'Tenant operators can modify voter_edits'
  ) THEN
    CREATE POLICY "Tenant operators can modify voter_edits"
      ON public.voter_edits
      FOR ALL
      TO authenticated
      USING (public.has_tenant_role(tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']))
      WITH CHECK (public.has_tenant_role(tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']));
  END IF;
END $$;

-- 3. Merge a single voter edit/vote/insert/delete into `public.voter_edits`
CREATE OR REPLACE FUNCTION public.upsert_tenant_voter_edit(
  p_tenant_id UUID,
  p_voter_id  TEXT,
  p_op_type   TEXT DEFAULT 'upsert',
  p_patch     JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_op  TEXT := CASE WHEN lower(COALESCE(p_op_type, 'upsert')) = 'delete' THEN 'delete' ELSE 'upsert' END;
  v_ts  TIMESTAMPTZ;
BEGIN
  IF v_op = 'delete' THEN
    IF NOT public.has_tenant_role(p_tenant_id, ARRAY['MANAGER', 'TENANT_ADMIN']) THEN
      RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
    END IF;
  ELSE
    IF NOT public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']) THEN
      RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
    END IF;
  END IF;

  INSERT INTO public.voter_edits (
    tenant_id, voter_id, op_type, patch, updated_at, updated_by
  ) VALUES (
    p_tenant_id,
    p_voter_id,
    v_op,
    COALESCE(p_patch, '{}'::jsonb),
    pg_catalog.now(),
    auth.uid()
  )
  ON CONFLICT (tenant_id, voter_id) DO UPDATE
  SET op_type = EXCLUDED.op_type,
      patch = CASE
        WHEN EXCLUDED.op_type = 'delete' THEN '{}'::jsonb
        ELSE COALESCE(public.voter_edits.patch, '{}'::jsonb) || COALESCE(EXCLUDED.patch, '{}'::jsonb)
      END,
      updated_at = pg_catalog.now(),
      updated_by = auth.uid()
  RETURNING updated_at INTO v_ts;

  RETURN pg_catalog.jsonb_build_object(
    'ok', true,
    'voter_id', p_voter_id,
    'op_type', v_op,
    'updated_at', v_ts
  );
END;
$$;

-- 4. Bulk merge for family-voting toggle or bulk allocate (`education`, `profession`, etc.)
CREATE OR REPLACE FUNCTION public.bulk_upsert_tenant_voter_edits(
  p_tenant_id UUID,
  p_voter_ids TEXT[],
  p_patch     JSONB
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_ts  TIMESTAMPTZ := pg_catalog.now();
  v_cnt INTEGER := 0;
BEGIN
  IF NOT public.has_tenant_role(p_tenant_id, ARRAY['OPERATOR', 'MANAGER', 'TENANT_ADMIN']) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  IF p_voter_ids IS NULL OR pg_catalog.array_length(p_voter_ids, 1) IS NULL THEN
    RETURN pg_catalog.jsonb_build_object('updated_count', 0, 'updated_at', v_ts);
  END IF;

  INSERT INTO public.voter_edits (
    tenant_id, voter_id, op_type, patch, updated_at, updated_by
  )
  SELECT
    p_tenant_id,
    vid,
    'upsert',
    COALESCE(p_patch, '{}'::jsonb),
    v_ts,
    auth.uid()
  FROM pg_catalog.unnest(p_voter_ids) AS vid
  WHERE vid IS NOT NULL AND pg_catalog.btrim(vid) <> ''
  ON CONFLICT (tenant_id, voter_id) DO UPDATE
  SET op_type = 'upsert',
      patch = COALESCE(public.voter_edits.patch, '{}'::jsonb) || COALESCE(EXCLUDED.patch, '{}'::jsonb),
      updated_at = v_ts,
      updated_by = auth.uid();

  GET DIAGNOSTICS v_cnt = ROW_COUNT;

  RETURN pg_catalog.jsonb_build_object(
    'updated_count', v_cnt,
    'updated_at', v_ts
  );
END;
$$;

-- 5. Keyset delta pull from lightweight `public.voter_edits`
CREATE OR REPLACE FUNCTION public.pull_tenant_voter_edits_delta(
  p_tenant_id UUID,
  p_since     TIMESTAMPTZ DEFAULT '1970-01-01T00:00:00Z'::timestamptz,
  p_after_id  TEXT DEFAULT NULL,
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
  v_since   TIMESTAMPTZ := COALESCE(p_since, '1970-01-01T00:00:00Z'::timestamptz);
  v_items   JSONB := '[]'::jsonb;
  v_last_ts TIMESTAMPTZ;
  v_last_id TEXT;
  v_cnt     INTEGER := 0;
BEGIN
  IF NOT public.current_user_has_tenant_access(p_tenant_id) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SET LOCAL statement_timeout = '15000ms';

  WITH chunk AS (
    SELECT
      e.voter_id,
      e.op_type,
      e.patch,
      e.updated_at
    FROM public.voter_edits e
    WHERE e.tenant_id = p_tenant_id
      AND (
        e.updated_at > v_since
        OR (e.updated_at = v_since AND (p_after_id IS NULL OR e.voter_id > p_after_id))
      )
    ORDER BY e.updated_at ASC, e.voter_id ASC
    LIMIT v_limit
  )
  SELECT
    COALESCE(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(c) ORDER BY c.updated_at ASC, c.voter_id ASC), '[]'::jsonb),
    (SELECT c2.updated_at FROM chunk c2 ORDER BY c2.updated_at DESC, c2.voter_id DESC LIMIT 1),
    (SELECT c2.voter_id FROM chunk c2 ORDER BY c2.updated_at DESC, c2.voter_id DESC LIMIT 1),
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

GRANT EXECUTE ON FUNCTION public.upsert_tenant_voter_edit(UUID, TEXT, TEXT, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.bulk_upsert_tenant_voter_edits(UUID, TEXT[], JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.pull_tenant_voter_edits_delta(UUID, TIMESTAMPTZ, TEXT, INTEGER) TO authenticated;

NOTIFY pgrst, 'reload schema';

