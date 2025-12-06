-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_profession_counts();

-- Create RPC function to get profession counts efficiently
CREATE OR REPLACE FUNCTION get_profession_counts()
RETURNS TABLE (
  profession TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(profession), ''), 'Others') as profession,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(profession), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
