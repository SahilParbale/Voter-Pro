-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_favour_counts();

-- Create RPC function to get party counts efficiently
-- Updated to look at the 'party' column and INCLUDE unassigned voters as 'Others'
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
    COALESCE(NULLIF(TRIM(party), ''), 'Others') as favour_status,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  -- Removed the WHERE clause that filtered out NULL/empty party
  -- We want to count them as 'Others'
  GROUP BY COALESCE(NULLIF(TRIM(party), ''), 'Others'), part_no
  ORDER BY voter_count DESC;
$$;
