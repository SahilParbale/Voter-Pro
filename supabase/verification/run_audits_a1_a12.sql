-- ============================================================================
-- Multi-Tenant Privilege & Security Audits (A1-A12) + A2.2 Column-Only Rollback Tests
-- Expected clean result for every query below: 0 unexpected rows.
-- Run after executing M5 (20261203_03_mt_rls_and_rpcs_cutover.sql).
-- ============================================================================

-- A1: Schema ACL check
SELECT n.nspname, acl.grantee::regrole, acl.privilege_type
FROM pg_catalog.pg_namespace n
CROSS JOIN pg_catalog.aclexplode(COALESCE(n.nspacl, pg_catalog.acldefault('n', n.nspowner))) AS acl
WHERE n.nspname = 'public' AND acl.grantee IN (0::oid, 'anon'::regrole);

-- A2.2: Effective Table + Column-Level Privilege Audit (anon, authenticated, service_role)
WITH target_roles(rolname) AS (
  VALUES ('anon'), ('authenticated'), ('service_role')
),
public_relations AS (
  SELECT c.oid, c.relname
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p', 'v', 'm')
),
table_violations AS (
  SELECT r.rolname AS grantee, pr.relname AS table_name, '*TABLE*'::text AS column_name,
         p.priv AS privilege_type, 'EFFECTIVE_TABLE_PRIV'::text AS check_kind
  FROM public_relations pr
  CROSS JOIN target_roles r
  CROSS JOIN pg_catalog.unnest(ARRAY['SELECT','INSERT','UPDATE','DELETE','TRUNCATE','REFERENCES','TRIGGER']) AS p(priv)
  WHERE pg_catalog.has_table_privilege(r.rolname, pr.oid, p.priv)
    AND (
      r.rolname IN ('anon', 'service_role')
      OR (
        r.rolname = 'authenticated' AND (
          pr.relname IN ('_internal_rebuild_locks', 'tenant_import_jobs', 'voter_import_staging')
          OR (pr.relname IN (
                'voters', 'voter_group_summaries', 'voter_dashboard_stats', 'voter_booth_stats',
                'voter_duplicate_groups', 'voter_duplicate_group_members',
                'tenant_version_state', 'tenant_audit_logs', 'platform_admins'
              ) AND p.priv <> 'SELECT')
        )
      )
    )
),
column_violations AS (
  SELECT r.rolname AS grantee, pr.relname AS table_name, a.attname AS column_name,
         cp.priv AS privilege_type, 'EFFECTIVE_COLUMN_PRIV'::text AS check_kind
  FROM public_relations pr
  JOIN pg_catalog.pg_attribute a ON a.attrelid = pr.oid AND a.attnum > 0 AND NOT a.attisdropped
  CROSS JOIN target_roles r
  CROSS JOIN pg_catalog.unnest(ARRAY['SELECT','INSERT','UPDATE','REFERENCES']) AS cp(priv)
  WHERE pg_catalog.has_column_privilege(r.rolname, pr.oid, a.attnum, cp.priv)
    AND (
      r.rolname IN ('anon', 'service_role')
      OR (
        r.rolname = 'authenticated' AND (
          pr.relname IN ('_internal_rebuild_locks', 'tenant_import_jobs', 'voter_import_staging')
          OR (pr.relname IN (
                'voters', 'voter_group_summaries', 'voter_dashboard_stats', 'voter_booth_stats',
                'voter_duplicate_groups', 'voter_duplicate_group_members',
                'tenant_version_state', 'tenant_audit_logs', 'platform_admins'
              ) AND cp.priv <> 'SELECT')
          OR (pr.relname = 'tenants' AND cp.priv IN ('INSERT','UPDATE','REFERENCES')
              AND (cp.priv <> 'UPDATE' OR a.attname IN ('id','status','created_at')))
          OR (pr.relname = 'tenant_memberships' AND cp.priv = 'UPDATE'
              AND a.attname IN ('id','tenant_id','user_id','created_at'))
          OR (pr.relname = 'tenant_settings' AND cp.priv IN ('INSERT','UPDATE')
              AND (cp.priv <> 'UPDATE' OR a.attname = 'tenant_id'))
          OR (pr.relname = 'user_profiles' AND (
                (cp.priv = 'INSERT' AND a.attname IN ('email','updated_at'))
                OR (cp.priv = 'UPDATE' AND a.attname IN ('user_id','email','updated_at'))
              ))
        )
      )
    )
)
SELECT * FROM table_violations
UNION ALL
SELECT * FROM column_violations;

-- A2.4: Sequence privileges (PUBLIC via aclexplode grantee=0::oid; roles via has_sequence_privilege)
SELECT c.relname AS sequence_name, 'PUBLIC'::text AS grantee, acl.privilege_type
FROM pg_catalog.pg_class c
JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN pg_catalog.aclexplode(COALESCE(c.relacl, pg_catalog.acldefault('S', c.relowner))) AS acl
WHERE n.nspname = 'public' AND c.relkind = 'S' AND acl.grantee = 0::oid
UNION ALL
SELECT c.relname AS sequence_name, r.rolname AS grantee, sp.priv AS privilege_type
FROM pg_catalog.pg_class c
JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN (VALUES ('anon'), ('authenticated'), ('service_role')) AS r(rolname)
CROSS JOIN pg_catalog.unnest(ARRAY['USAGE', 'SELECT', 'UPDATE']) AS sp(priv)
WHERE n.nspname = 'public' AND c.relkind = 'S'
  AND pg_catalog.has_sequence_privilege(r.rolname, c.oid, sp.priv);

-- A6 & A9 & A11.4: SECURITY DEFINER search_path='', owner='postgres', zero dynamic EXECUTE
SELECT n.nspname || '.' || p.proname || '(' || pg_catalog.pg_get_function_identity_arguments(p.oid) || ')' AS sig,
       pg_catalog.pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       (p.prosrc ~* '\mEXECUTE\s+') AS uses_dynamic_sql
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prosecdef = true
  AND (
    pg_catalog.pg_get_userbyid(p.proowner) <> 'postgres'
    OR p.prosrc ~* '\mEXECUTE\s+'
    OR NOT EXISTS (
      SELECT 1
      FROM pg_catalog.unnest(COALESCE(p.proconfig, ARRAY[]::text[])) AS cfg
      WHERE pg_catalog.split_part(cfg, '=', 1) = 'search_path'
        AND pg_catalog.btrim(pg_catalog.substr(cfg, pg_catalog.strpos(cfg, '=') + 1), ' "''') = ''
    )
  );

-- A11.5: Verify internal helpers have ZERO API/PUBLIC grants
SELECT n.nspname || '.' || p.proname || '(' || pg_catalog.pg_get_function_identity_arguments(p.oid) || ')' AS sig,
       acl.grantee::regrole, acl.privilege_type
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN pg_catalog.aclexplode(COALESCE(p.proacl, pg_catalog.acldefault('f', p.proowner))) AS acl
WHERE n.nspname = 'public'
  AND p.proname IN (
    '_refresh_tenant_summaries_core','_reconcile_voter_duplicate_state',
    '_compute_duplicate_clusters_for_voters','_apply_voter_summary_deltas',
    '_apply_dashboard_deltas','_bump_tenant_summary_version'
  )
  AND acl.grantee IN (0::oid, 'anon'::regrole, 'authenticated'::regrole, 'service_role'::regrole);

-- A11.6: Role BypassRLS / Superuser check
SELECT rolname, rolsuper, rolbypassrls
FROM pg_catalog.pg_roles
WHERE (rolsuper = true OR rolbypassrls = true)
  AND rolname NOT IN (
    'postgres',
    'supabase_admin',
    'supabase_auth_admin',
    'supabase_storage_admin',
    'supabase_read_only_user',
    'supabase_etl_admin',
    'service_role'
  );
