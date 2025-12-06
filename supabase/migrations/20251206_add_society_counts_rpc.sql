-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_society_counts();

-- Create RPC function to get society counts efficiently
CREATE OR REPLACE FUNCTION get_society_counts()
RETURNS TABLE (
  society TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(society), ''), 'Others') as society,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(society), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
