-- ============================================================================
-- Enable instant cross-device Realtime updates on public.voter_edits
-- ============================================================================
-- Sets REPLICA IDENTITY FULL so UPDATE / DELETE events include full row data,
-- and adds public.voter_edits to the supabase_realtime publication so logged-in
-- devices in the same constituency receive changes within milliseconds.
-- RLS policies on public.voter_edits enforce tenant isolation on subscriptions.

ALTER TABLE public.voter_edits REPLICA IDENTITY FULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'voter_edits'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.voter_edits;
  END IF;
END $$;

