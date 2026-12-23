-- ============================================================================
-- Finalize Goa Mandrem Roll Replacement (run once in Supabase SQL Editor)
-- Cleans any leftover staging rows, renames tenant to AC 1 - Mandrem (Goa),
-- rebuilds all group/booth/dashboard/duplicate summaries, and runs ANALYZE.
-- ============================================================================

DELETE FROM public.voter_import_staging
WHERE tenant_id = '00000000-0000-4000-8000-000000000001'::uuid;

UPDATE public.tenants
SET name = 'AC 1 - Mandrem (Goa)',
    updated_at = pg_catalog.now()
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid;

SELECT public._refresh_tenant_summaries_core('00000000-0000-4000-8000-000000000001'::uuid);

ANALYZE public.voters;

