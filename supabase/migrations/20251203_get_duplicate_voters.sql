-- Add party_worker_mobile column if it doesn't exist
ALTER TABLE public.voters ADD COLUMN IF NOT EXISTS party_worker_mobile TEXT;

-- Function to get duplicate voters based on name and relative name
CREATE OR REPLACE FUNCTION get_duplicate_voters()
RETURNS SETOF voters
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT * FROM voters
  WHERE (applicant_full_name, relation_full_name) IN (
    SELECT applicant_full_name, relation_full_name
    FROM voters
    GROUP BY applicant_full_name, relation_full_name
    HAVING COUNT(*) > 1
  )
  ORDER BY applicant_full_name, relation_full_name, slnoinpart;
$$;
