-- Create composite index to speed up duplicate detection
CREATE INDEX IF NOT EXISTS idx_voters_names_composite 
ON public.voters(applicant_full_name, relation_full_name);

-- Optimize the function to use a JOIN which exploits the index better than the IN clause
CREATE OR REPLACE FUNCTION get_duplicate_voters()
RETURNS SETOF voters
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT v.* 
  FROM voters v
  INNER JOIN (
    SELECT applicant_full_name, relation_full_name
    FROM voters
    GROUP BY applicant_full_name, relation_full_name
    HAVING COUNT(*) > 1
  ) dup ON v.applicant_full_name = dup.applicant_full_name 
       AND v.relation_full_name = dup.relation_full_name
  ORDER BY v.applicant_full_name, v.relation_full_name, v.slnoinpart;
$$;
