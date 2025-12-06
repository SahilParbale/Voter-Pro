-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_family_counts();

-- Create RPC function to get family counts efficiently
-- Groups voters by house_number (family identifier)
CREATE OR REPLACE FUNCTION get_family_counts()
RETURNS TABLE (
  house_number TEXT,
  part_no TEXT,
  voter_count BIGINT,
  sample_address TEXT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(NULLIF(TRIM(house_number), ''), 'Unknown') as house_number,
    part_no,
    COUNT(*) as voter_count,
    MAX(COALESCE(v_address, v_address_l1, '')) as sample_address
  FROM voters
  WHERE COALESCE(NULLIF(TRIM(house_number), ''), '') != ''
  GROUP BY COALESCE(NULLIF(TRIM(house_number), ''), 'Unknown'), part_no
  ORDER BY voter_count DESC, house_number;
$$;
