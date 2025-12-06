-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_nagar_counts();

-- Create RPC function to get nagar counts efficiently
CREATE OR REPLACE FUNCTION get_nagar_counts()
RETURNS TABLE (
  nagar TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(nagar), ''), 'Others') as nagar,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(nagar), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
