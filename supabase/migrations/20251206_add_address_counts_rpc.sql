-- Create RPC function to get address counts efficiently
CREATE OR REPLACE FUNCTION get_address_counts()
RETURNS TABLE (
  address TEXT,
  address_en TEXT,
  address_mr TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  SELECT 
    COALESCE(v_address, v_address_l1, '') as address,
    COALESCE(v_address_l1, '') as address_en,
    COALESCE(v_address, '') as address_mr,
    part_no,
    COUNT(*) as voter_count
  FROM voters
  WHERE COALESCE(v_address, v_address_l1, '') != ''
  GROUP BY 
    COALESCE(v_address, v_address_l1, ''),
    COALESCE(v_address_l1, ''),
    COALESCE(v_address, ''),
    part_no
  ORDER BY address;
$$;
