-- Create optimized RPC function to get caste with counts for favour allocation
DROP FUNCTION IF EXISTS get_caste_with_counts();

CREATE OR REPLACE FUNCTION get_caste_with_counts()
RETURNS TABLE (
  caste_name TEXT,
  count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(caste), ''), 'Others') as caste_name,
    COUNT(*) as count
  FROM voters
  GROUP BY COALESCE(NULLIF(TRIM(caste), ''), 'Others')
  ORDER BY count DESC;
$$;
