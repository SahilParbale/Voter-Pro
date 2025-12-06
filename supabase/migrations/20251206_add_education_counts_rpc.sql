-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_education_counts();

-- Create RPC function to get education counts efficiently
CREATE OR REPLACE FUNCTION get_education_counts()
RETURNS TABLE (
  education TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(education), ''), 'Others') as education,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(education), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
