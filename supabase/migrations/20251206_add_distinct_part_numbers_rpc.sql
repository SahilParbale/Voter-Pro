-- Create RPC function to get distinct part numbers efficiently
CREATE OR REPLACE FUNCTION get_distinct_part_numbers()
RETURNS TABLE (part_no TEXT) 
LANGUAGE SQL
STABLE
AS $$
  SELECT DISTINCT voters.part_no
  FROM voters
  WHERE voters.part_no IS NOT NULL AND voters.part_no != ''
  ORDER BY voters.part_no;
$$;
