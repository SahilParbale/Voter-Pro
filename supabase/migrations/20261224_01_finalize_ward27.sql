-- ============================================================================
-- Finalize Ward 27 Excel Replacement (run in Supabase SQL Editor if summary RPC
-- hit the API statement timeout over HTTP)
-- ============================================================================

DELETE FROM public.voter_import_staging
WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid;

UPDATE public.tenants
SET name = 'Default Constituency',
    updated_at = pg_catalog.now()
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid;

SELECT public._refresh_tenant_summaries_core('00000000-0000-4000-8000-000000000001'::uuid);

ANALYZE public.voters;

