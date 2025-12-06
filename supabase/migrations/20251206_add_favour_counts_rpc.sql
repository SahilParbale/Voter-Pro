-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_favour_counts();

-- Create RPC function to get favour/party counts efficiently
CREATE OR REPLACE FUNCTION get_favour_counts()
RETURNS TABLE (
  favour_status TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(favor_status), ''), 'Others') as favour_status,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  WHERE COALESCE(LOWER(TRIM(favor_status)), '') != 'voted'
  GROUP BY COALESCE(NULLIF(TRIM(favor_status), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
