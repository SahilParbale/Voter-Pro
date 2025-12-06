-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_caste_counts();

-- Create RPC function to get caste counts efficiently
CREATE OR REPLACE FUNCTION get_caste_counts()
RETURNS TABLE (
  caste TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(caste), ''), 'Others') as caste,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(caste), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
