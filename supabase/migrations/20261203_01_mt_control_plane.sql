-- ============================================================================
-- M1: Multi-Tenant Control Plane & Staging Tables (100% Additive)
-- Target Project: wqmemdlmamqojtmzcoja
-- Safe to run with zero changes to existing public.voters / summaries / stats.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 1. Tenants Registry
CREATE TABLE IF NOT EXISTS public.tenants (
  id         UUID PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  name       TEXT NOT NULL,
  slug       TEXT NOT NULL UNIQUE,
  status     TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'archived')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 2. Tenant Settings (client-configurable org preferences; version stored separately)
CREATE TABLE IF NOT EXISTS public.tenant_settings (
  tenant_id             UUID PRIMARY KEY REFERENCES public.tenants(id) ON DELETE CASCADE,
  default_language      TEXT NOT NULL DEFAULT 'mr' CHECK (default_language IN ('en', 'hi', 'mr', 'ta')),
  ward_title            TEXT,
  ward_boundary_geojson JSONB,
  feature_flags         JSONB NOT NULL DEFAULT '{}'::jsonb,
  branding              JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 3. Dedicated Zero-Client-Write Tenant Version State (Single-Owner summary_version)
CREATE TABLE IF NOT EXISTS public.tenant_version_state (
  tenant_id       UUID PRIMARY KEY REFERENCES public.tenants(id) ON DELETE CASCADE,
  summary_version BIGINT NOT NULL DEFAULT 1,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 4. Platform Super Admins (Never writable by authenticated or anon; SQL/postgres only)
CREATE TABLE IF NOT EXISTS public.platform_admins (
  user_id    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  granted_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  notes      TEXT
);

-- 5. User Profiles (4-tier privacy; email synced from auth.users)
CREATE TABLE IF NOT EXISTS public.user_profiles (
  user_id               UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name             TEXT NOT NULL DEFAULT '',
  mobile_number         TEXT,
  email                 TEXT,
  last_active_tenant_id UUID REFERENCES public.tenants(id) ON DELETE SET NULL,
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 6. Tenant Memberships ('SUPER_ADMIN' lives strictly in platform_admins, never assignable here)
CREATE TABLE IF NOT EXISTS public.tenant_memberships (
  id         UUID PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  tenant_id  UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  user_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role       TEXT NOT NULL CHECK (role IN ('TENANT_ADMIN', 'MANAGER', 'OPERATOR', 'VIEWER')),
  status     TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'invited', 'suspended')),
  invited_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_tenant_memberships_tenant_user UNIQUE (tenant_id, user_id)
);

-- 7. Tenant Audit Logs
CREATE TABLE IF NOT EXISTS public.tenant_audit_logs (
  id            BIGSERIAL PRIMARY KEY,
  tenant_id     UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  actor_user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  action        TEXT NOT NULL,
  metadata      JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 8. Internal Rebuild Lock State (Zero client/service_role privileges)
CREATE TABLE IF NOT EXISTS public._internal_rebuild_locks (
  tenant_id   UUID PRIMARY KEY REFERENCES public.tenants(id) ON DELETE CASCADE,
  backend_pid INTEGER NOT NULL,
  locked_at   TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

-- 9. Staged Bulk Import Jobs & Isolated Staging Rows
CREATE TABLE IF NOT EXISTS public.tenant_import_jobs (
  id               UUID PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  tenant_id        UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  status           TEXT NOT NULL DEFAULT 'IMPORTING'
                   CHECK (status IN ('IMPORTING', 'FINALIZING', 'READY', 'FAILED', 'CANCELLED')),
  staged_row_count BIGINT NOT NULL DEFAULT 0,
  applied_row_count BIGINT NOT NULL DEFAULT 0,
  error_message    TEXT,
  started_by       UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now()
);

CREATE TABLE IF NOT EXISTS public.voter_import_staging (
  job_id    UUID NOT NULL REFERENCES public.tenant_import_jobs(id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  row_num   BIGINT NOT NULL,
  payload   JSONB NOT NULL,
  CONSTRAINT pk_voter_import_staging PRIMARY KEY (job_id, row_num)
);

-- 10. Precomputed Duplicate Groups (member join table created in M3 after voters.tenant_id is validated)
CREATE TABLE IF NOT EXISTS public.voter_duplicate_groups (
  id                  BIGSERIAL PRIMARY KEY,
  tenant_id           UUID NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  duplicate_key       TEXT NOT NULL,
  display_name_mr     TEXT NOT NULL,
  display_name_en     TEXT,
  display_relation_mr TEXT,
  display_relation_en TEXT,
  gender              TEXT NOT NULL,
  age_min             INTEGER,
  age_max             INTEGER,
  confidence          TEXT NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'HOUSEHOLD_EXACT')),
  voter_count         BIGINT NOT NULL CHECK (voter_count >= 2),
  created_at          TIMESTAMPTZ NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_dup_groups_tenant_id UNIQUE (tenant_id, id),
  CONSTRAINT uq_dup_groups_tenant_key UNIQUE (tenant_id, duplicate_key)
);

-- Control-plane indexes
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_user_status
  ON public.tenant_memberships (user_id, status, tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_tenant_role
  ON public.tenant_memberships (tenant_id, role, status);
CREATE INDEX IF NOT EXISTS idx_tenant_audit_logs_tenant_time
  ON public.tenant_audit_logs (tenant_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_dup_groups_tenant_cursor
  ON public.voter_duplicate_groups (tenant_id, voter_count DESC, id ASC);

-- 11. Seed Default Tenant (owns the existing 64,284 voters)
INSERT INTO public.tenants (id, name, slug, status)
VALUES (
  '00000000-0000-4000-8000-000000000001'::uuid,
  'Default Constituency',
  'default-ward',
  'active'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.tenant_settings (tenant_id, default_language, ward_title)
VALUES (
  '00000000-0000-4000-8000-000000000001'::uuid,
  'mr',
  'Default Ward'
)
ON CONFLICT (tenant_id) DO NOTHING;

INSERT INTO public.tenant_version_state (tenant_id, summary_version)
VALUES (
  '00000000-0000-4000-8000-000000000001'::uuid,
  1
)
ON CONFLICT (tenant_id) DO NOTHING;

-- Baseline sanity verification for M1
SELECT
  (SELECT pg_catalog.count(*) FROM public.tenants WHERE id = '00000000-0000-4000-8000-000000000001'::uuid) AS default_tenant_ready,
  (SELECT pg_catalog.count(*) FROM public.voters) AS untouched_voters_count;
