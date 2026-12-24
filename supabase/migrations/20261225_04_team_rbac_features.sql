-- ============================================================================
-- Tenant-Scoped Team Management & Feature-Level RBAC (`My Team`)
-- Adds:
--   1. `allowed_features JSONB` on `public.tenant_memberships` (`NULL` = full role
--      access; JSONB array = strictly visible/permitted feature keys for that ID).
--   2. Updated `public.get_my_tenants()` returning `allowed_features` cleanly.
--   3. Server-side SECURITY DEFINER RPCs scoped strictly to `p_tenant_id` for
--      `TENANT_ADMIN` / `SUPER_ADMIN`:
--        - `list_tenant_team_members(p_tenant_id)`
--        - `create_tenant_team_member(...)` (creates Supabase Auth ID + password +
--          profile + tenant membership under the exact same tenant data holder)
--        - `update_tenant_team_member(...)` (updates role, status, checked features,
--          name/mobile, or optional password reset)
--        - `delete_tenant_team_member(p_tenant_id, p_target_user_id)`
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

ALTER TABLE public.tenant_memberships
  ADD COLUMN IF NOT EXISTS allowed_features JSONB DEFAULT NULL;

GRANT SELECT (allowed_features) ON public.tenant_memberships TO authenticated;

DROP FUNCTION IF EXISTS public.get_my_tenants();

CREATE OR REPLACE FUNCTION public.get_my_tenants()
RETURNS TABLE (
  tenant_id             UUID,
  name                  TEXT,
  slug                  TEXT,
  status                TEXT,
  role                  TEXT,
  default_language      TEXT,
  ward_title            TEXT,
  ward_boundary_geojson JSONB,
  feature_flags         JSONB,
  allowed_features      JSONB,
  summary_version       BIGINT
)
LANGUAGE SQL
STABLE
SECURITY INVOKER
SET search_path = ''
AS $get_tenants$
  SELECT
    t.id AS tenant_id,
    t.name,
    t.slug,
    t.status,
    CASE WHEN public.is_super_admin() THEN 'SUPER_ADMIN'::text ELSE m.role END AS role,
    COALESCE(ts.default_language, 'mr') AS default_language,
    ts.ward_title,
    ts.ward_boundary_geojson,
    COALESCE(ts.feature_flags, '{}'::jsonb) AS feature_flags,
    CASE WHEN public.is_super_admin() THEN NULL::jsonb ELSE m.allowed_features END AS allowed_features,
    COALESCE(tv.summary_version, 1) AS summary_version
  FROM public.tenants t
  LEFT JOIN public.tenant_memberships m
    ON m.tenant_id = t.id AND m.user_id = (SELECT auth.uid()) AND m.status = 'active'
  LEFT JOIN public.tenant_settings ts ON ts.tenant_id = t.id
  LEFT JOIN public.tenant_version_state tv ON tv.tenant_id = t.id
  WHERE t.status = 'active'
    AND (public.is_super_admin() OR m.id IS NOT NULL)
  ORDER BY t.created_at ASC, t.name ASC;
$get_tenants$;

GRANT EXECUTE ON FUNCTION public.get_my_tenants() TO authenticated;

-- Helper: Normalize Login ID (short username -> username@team.voterpro.local)
CREATE OR REPLACE FUNCTION public._normalize_team_login_email(p_login_id TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $norm_email$
DECLARE
  v_clean TEXT := pg_catalog.lower(pg_catalog.btrim(COALESCE(p_login_id, '')));
BEGIN
  IF v_clean = '' THEN
    RETURN '';
  END IF;
  IF pg_catalog.strpos(v_clean, '@') > 0 THEN
    RETURN v_clean;
  END IF;
  v_clean := pg_catalog.regexp_replace(v_clean, '[^a-z0-9._-]', '', 'g');
  IF v_clean = '' THEN
    RETURN '';
  END IF;
  RETURN v_clean || '@team.voterpro.local';
END;
$norm_email$;

REVOKE ALL ON FUNCTION public._normalize_team_login_email(TEXT) FROM PUBLIC, anon, authenticated, service_role;

-- Helper: Strict single-administrator verification (SUPER_ADMIN or unrestricted TENANT_ADMIN)
CREATE OR REPLACE FUNCTION public._is_tenant_primary_admin(p_tenant_id UUID, p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $primary_admin$
  SELECT
    p_user_id IS NOT NULL
    AND (
      public.is_super_admin()
      OR EXISTS (
        SELECT 1
        FROM public.tenant_memberships m
        WHERE m.tenant_id = p_tenant_id
          AND m.user_id = p_user_id
          AND m.role = 'TENANT_ADMIN'
          AND m.status = 'active'
          AND m.allowed_features IS NULL
      )
    );
$primary_admin$;

REVOKE ALL ON FUNCTION public._is_tenant_primary_admin(UUID, UUID) FROM PUBLIC, anon, authenticated, service_role;

-- 1. List team members for active tenant
CREATE OR REPLACE FUNCTION public.list_tenant_team_members(p_tenant_id UUID)
RETURNS TABLE (
  membership_id    UUID,
  user_id          UUID,
  login_id         TEXT,
  full_name        TEXT,
  mobile_number    TEXT,
  role             TEXT,
  status           TEXT,
  allowed_features JSONB,
  created_at       TIMESTAMPTZ,
  updated_at       TIMESTAMPTZ,
  is_self          BOOLEAN
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth, pg_catalog
AS $list_team$
DECLARE
  v_caller UUID := (SELECT auth.uid());
BEGIN
  IF NOT public._is_tenant_primary_admin(p_tenant_id, v_caller) THEN
    RAISE EXCEPTION 'Forbidden: Only the Administrator can manage team members' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    m.id AS membership_id,
    m.user_id,
    COALESCE(up.email, au.email, '')::text AS login_id,
    COALESCE(NULLIF(up.full_name, ''), COALESCE(au.raw_user_meta_data->>'full_name', ''), '')::text AS full_name,
    COALESCE(up.mobile_number, '')::text AS mobile_number,
    m.role::text,
    m.status::text,
    m.allowed_features,
    m.created_at,
    m.updated_at,
    (m.user_id = v_caller) AS is_self
  FROM public.tenant_memberships m
  LEFT JOIN auth.users au ON au.id = m.user_id
  LEFT JOIN public.user_profiles up ON up.user_id = m.user_id
  WHERE m.tenant_id = p_tenant_id
  ORDER BY
    (m.role = 'TENANT_ADMIN') DESC,
    m.created_at DESC;
END;
$list_team$;

REVOKE ALL ON FUNCTION public.list_tenant_team_members(UUID) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.list_tenant_team_members(UUID) TO authenticated;

-- 2. Create ID + Password + RBAC team member inside same tenant
CREATE OR REPLACE FUNCTION public.create_tenant_team_member(
  p_tenant_id        UUID,
  p_login_id         TEXT,
  p_password         TEXT,
  p_full_name        TEXT,
  p_mobile           TEXT DEFAULT NULL,
  p_role             TEXT DEFAULT 'OPERATOR',
  p_allowed_features JSONB DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions, pg_catalog
AS $create_team$
DECLARE
  v_caller   UUID := (SELECT auth.uid());
  v_email    TEXT := public._normalize_team_login_email(p_login_id);
  v_name     TEXT := pg_catalog.btrim(COALESCE(p_full_name, ''));
  v_mobile   TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_mobile, '')), '');
  v_role     TEXT := COALESCE(NULLIF(pg_catalog.upper(pg_catalog.btrim(p_role)), ''), 'OPERATOR');
  v_uid      UUID;
  v_mid      UUID;
  v_hash     TEXT;
  v_other_tc BIGINT := 0;
BEGIN
  IF NOT public._is_tenant_primary_admin(p_tenant_id, v_caller) THEN
    RAISE EXCEPTION 'Forbidden: Only the Administrator can add team members' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p_tenant_id AND t.status = 'active') THEN
    RAISE EXCEPTION 'Tenant inactive or missing' USING ERRCODE = '42501';
  END IF;

  IF v_email = '' THEN
    RAISE EXCEPTION 'Valid Login ID or email is required' USING ERRCODE = '22023';
  END IF;

  IF pg_catalog.length(COALESCE(p_password, '')) < 6 THEN
    RAISE EXCEPTION 'Password must be at least 6 characters' USING ERRCODE = '22023';
  END IF;

  IF v_role NOT IN ('MANAGER', 'OPERATOR', 'VIEWER') THEN
    RAISE EXCEPTION 'Team members can only have MANAGER, OPERATOR, or VIEWER role' USING ERRCODE = '22023';
  END IF;

  IF p_allowed_features IS NOT NULL AND pg_catalog.jsonb_typeof(p_allowed_features) <> 'array' THEN
    RAISE EXCEPTION 'allowed_features must be null or JSON array' USING ERRCODE = '22023';
  END IF;

  SELECT u.id INTO v_uid
  FROM auth.users u
  WHERE pg_catalog.lower(u.email) = v_email
  LIMIT 1;

  v_hash := crypt(p_password, gen_salt('bf', 10));

  IF v_uid IS NOT NULL THEN
    IF EXISTS (SELECT 1 FROM public.platform_admins pa WHERE pa.user_id = v_uid) THEN
      RAISE EXCEPTION 'Cannot reassign a platform admin account' USING ERRCODE = '42501';
    END IF;
    SELECT pg_catalog.count(*) INTO v_other_tc
    FROM public.tenant_memberships m
    WHERE m.user_id = v_uid AND m.tenant_id <> p_tenant_id;
    IF v_other_tc > 0 THEN
      RAISE EXCEPTION 'Login ID already belongs to another workspace' USING ERRCODE = '23505';
    END IF;
    IF EXISTS (
      SELECT 1 FROM public.tenant_memberships m
      WHERE m.user_id = v_uid AND m.tenant_id = p_tenant_id
    ) THEN
      RAISE EXCEPTION 'Team member with this Login ID already exists' USING ERRCODE = '23505';
    END IF;

    UPDATE auth.users
    SET encrypted_password = v_hash,
        email_confirmed_at = COALESCE(email_confirmed_at, pg_catalog.now()),
        raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb)
          || pg_catalog.jsonb_build_object('full_name', v_name, 'mobile_number', COALESCE(v_mobile, '')),
        updated_at = pg_catalog.now()
    WHERE id = v_uid;
  ELSE
    v_uid := pg_catalog.gen_random_uuid();

    INSERT INTO auth.users (
      instance_id,
      id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_app_meta_data,
      raw_user_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token,
      email_change_token_new,
      email_change
    ) VALUES (
      '00000000-0000-0000-0000-000000000000'::uuid,
      v_uid,
      'authenticated',
      'authenticated',
      v_email,
      v_hash,
      pg_catalog.now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      pg_catalog.jsonb_build_object(
        'sub', v_uid::text,
        'email', v_email,
        'email_verified', true,
        'phone_verified', false,
        'full_name', v_name,
        'mobile_number', COALESCE(v_mobile, '')
      ),
      pg_catalog.now(),
      pg_catalog.now(),
      '',
      '',
      '',
      ''
    );

    INSERT INTO auth.identities (
      id,
      provider_id,
      user_id,
      identity_data,
      provider,
      last_sign_in_at,
      created_at,
      updated_at
    ) VALUES (
      pg_catalog.gen_random_uuid(),
      v_uid::text,
      v_uid,
      pg_catalog.jsonb_build_object(
        'sub', v_uid::text,
        'email', v_email,
        'email_verified', true,
        'phone_verified', false
      ),
      'email',
      pg_catalog.now(),
      pg_catalog.now(),
      pg_catalog.now()
    );
  END IF;

  INSERT INTO public.user_profiles (user_id, full_name, mobile_number, email, last_active_tenant_id)
  VALUES (v_uid, v_name, v_mobile, v_email, p_tenant_id)
  ON CONFLICT (user_id) DO UPDATE
    SET full_name = EXCLUDED.full_name,
        mobile_number = EXCLUDED.mobile_number,
        email = EXCLUDED.email,
        last_active_tenant_id = COALESCE(public.user_profiles.last_active_tenant_id, p_tenant_id),
        updated_at = pg_catalog.now();

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, status, allowed_features, invited_by)
  VALUES (p_tenant_id, v_uid, v_role, 'active', p_allowed_features, v_caller)
  ON CONFLICT (tenant_id, user_id) DO UPDATE
    SET role = EXCLUDED.role,
        status = 'active',
        allowed_features = EXCLUDED.allowed_features,
        updated_at = pg_catalog.now()
  RETURNING id INTO v_mid;

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (
    p_tenant_id,
    v_caller,
    'TEAM_MEMBER_CREATED',
    pg_catalog.jsonb_build_object(
      'target_user_id', v_uid,
      'login_id', v_email,
      'role', v_role,
      'allowed_features', p_allowed_features
    )
  );

  RETURN pg_catalog.jsonb_build_object(
    'membership_id', v_mid,
    'user_id', v_uid,
    'login_id', v_email,
    'role', v_role,
    'status', 'active',
    'allowed_features', p_allowed_features
  );
END;
$create_team$;

REVOKE ALL ON FUNCTION public.create_tenant_team_member(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, JSONB) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_team_member(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, JSONB) TO authenticated;

-- 3. Update existing team member (role, status, allowed features, profile, optional password reset)
CREATE OR REPLACE FUNCTION public.update_tenant_team_member(
  p_tenant_id        UUID,
  p_target_user_id   UUID,
  p_full_name        TEXT,
  p_mobile           TEXT DEFAULT NULL,
  p_role             TEXT DEFAULT 'OPERATOR',
  p_status           TEXT DEFAULT 'active',
  p_allowed_features JSONB DEFAULT NULL,
  p_new_password     TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions, pg_catalog
AS $update_team$
DECLARE
  v_caller   UUID := (SELECT auth.uid());
  v_name     TEXT := pg_catalog.btrim(COALESCE(p_full_name, ''));
  v_mobile   TEXT := NULLIF(pg_catalog.btrim(COALESCE(p_mobile, '')), '');
  v_role     TEXT := COALESCE(NULLIF(pg_catalog.upper(pg_catalog.btrim(p_role)), ''), 'OPERATOR');
  v_status   TEXT := COALESCE(NULLIF(pg_catalog.lower(pg_catalog.btrim(p_status)), ''), 'active');
  v_pass     TEXT := COALESCE(p_new_password, '');
  v_other_tc BIGINT := 0;
BEGIN
  IF NOT public._is_tenant_primary_admin(p_tenant_id, v_caller) THEN
    RAISE EXCEPTION 'Forbidden: Only the Administrator can edit team members' USING ERRCODE = '42501';
  END IF;

  IF v_role NOT IN ('MANAGER', 'OPERATOR', 'VIEWER') THEN
    RAISE EXCEPTION 'Team members can only have MANAGER, OPERATOR, or VIEWER role' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.tenant_memberships m
    WHERE m.tenant_id = p_tenant_id
      AND m.user_id = p_target_user_id
      AND m.role = 'TENANT_ADMIN'
  ) THEN
    RAISE EXCEPTION 'Administrator account cannot be modified here' USING ERRCODE = '42501';
  END IF;

  IF v_status NOT IN ('active', 'suspended') THEN
    RAISE EXCEPTION 'Invalid status: %', v_status USING ERRCODE = '22023';
  END IF;

  IF p_allowed_features IS NOT NULL AND pg_catalog.jsonb_typeof(p_allowed_features) <> 'array' THEN
    RAISE EXCEPTION 'allowed_features must be null or JSON array' USING ERRCODE = '22023';
  END IF;

  IF v_pass <> '' THEN
    IF pg_catalog.length(v_pass) < 6 THEN
      RAISE EXCEPTION 'Password must be at least 6 characters' USING ERRCODE = '22023';
    END IF;
    SELECT pg_catalog.count(*) INTO v_other_tc
    FROM public.tenant_memberships m
    WHERE m.user_id = p_target_user_id AND m.tenant_id <> p_tenant_id;
    IF v_other_tc > 0 OR EXISTS (SELECT 1 FROM public.platform_admins pa WHERE pa.user_id = p_target_user_id) THEN
      RAISE EXCEPTION 'Cannot reset password for multi-workspace or platform admin account' USING ERRCODE = '42501';
    END IF;

    UPDATE auth.users
    SET encrypted_password = crypt(v_pass, gen_salt('bf', 10)),
        email_confirmed_at = COALESCE(email_confirmed_at, pg_catalog.now()),
        updated_at = pg_catalog.now()
    WHERE id = p_target_user_id;
  END IF;

  UPDATE public.tenant_memberships
  SET role = v_role,
      status = v_status,
      allowed_features = p_allowed_features,
      updated_at = pg_catalog.now()
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Team member not found in this workspace' USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.user_profiles
  SET full_name = CASE WHEN v_name <> '' THEN v_name ELSE full_name END,
      mobile_number = v_mobile,
      updated_at = pg_catalog.now()
  WHERE user_id = p_target_user_id;

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (
    p_tenant_id,
    v_caller,
    'TEAM_MEMBER_UPDATED',
    pg_catalog.jsonb_build_object(
      'target_user_id', p_target_user_id,
      'role', v_role,
      'status', v_status,
      'allowed_features', p_allowed_features,
      'password_reset', (v_pass <> '')
    )
  );

  RETURN pg_catalog.jsonb_build_object('updated', true);
END;
$update_team$;

REVOKE ALL ON FUNCTION public.update_tenant_team_member(UUID, UUID, TEXT, TEXT, TEXT, TEXT, JSONB, TEXT) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.update_tenant_team_member(UUID, UUID, TEXT, TEXT, TEXT, TEXT, JSONB, TEXT) TO authenticated;

-- 4. Delete team member from active tenant (and free auth user if exclusive to this tenant)
CREATE OR REPLACE FUNCTION public.delete_tenant_team_member(
  p_tenant_id      UUID,
  p_target_user_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, pg_catalog
AS $delete_team$
DECLARE
  v_caller      UUID := (SELECT auth.uid());
  v_remaining   BIGINT := 0;
  v_auth_deleted BOOLEAN := FALSE;
BEGIN
  IF NOT public._is_tenant_primary_admin(p_tenant_id, v_caller) THEN
    RAISE EXCEPTION 'Forbidden: Only the Administrator can delete team members' USING ERRCODE = '42501';
  END IF;

  IF p_target_user_id = v_caller OR EXISTS (
    SELECT 1 FROM public.tenant_memberships m
    WHERE m.tenant_id = p_tenant_id
      AND m.user_id = p_target_user_id
      AND m.role = 'TENANT_ADMIN'
  ) THEN
    RAISE EXCEPTION 'Administrator account cannot be deleted' USING ERRCODE = '42501';
  END IF;

  IF EXISTS (SELECT 1 FROM public.platform_admins pa WHERE pa.user_id = p_target_user_id) THEN
    RAISE EXCEPTION 'Cannot delete a platform admin account' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.tenant_memberships
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Team member not found in this workspace' USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.tenant_audit_logs (tenant_id, actor_user_id, action, metadata)
  VALUES (
    p_tenant_id,
    v_caller,
    'TEAM_MEMBER_DELETED',
    pg_catalog.jsonb_build_object('target_user_id', p_target_user_id)
  );

  SELECT pg_catalog.count(*) INTO v_remaining
  FROM public.tenant_memberships m
  WHERE m.user_id = p_target_user_id;

  IF v_remaining = 0 THEN
    DELETE FROM auth.users WHERE id = p_target_user_id;
    v_auth_deleted := FOUND;
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'deleted', true,
    'auth_user_deleted', v_auth_deleted
  );
END;
$delete_team$;

REVOKE ALL ON FUNCTION public.delete_tenant_team_member(UUID, UUID) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.delete_tenant_team_member(UUID, UUID) TO authenticated;

NOTIFY pgrst, 'reload schema';

