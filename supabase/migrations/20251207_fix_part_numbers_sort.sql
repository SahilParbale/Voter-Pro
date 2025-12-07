-- Fix the get_distinct_part_numbers function to sort part numbers numerically instead of alphabetically
DROP FUNCTION IF EXISTS get_distinct_part_numbers();

CREATE OR REPLACE FUNCTION get_distinct_part_numbers()
RETURNS TABLE (part_no TEXT) 
LANGUAGE SQL
STABLE
AS $$
  SELECT voters.part_no
  FROM voters
  WHERE voters.part_no IS NOT NULL AND voters.part_no != ''
  GROUP BY voters.part_no
  ORDER BY CAST(voters.part_no AS INTEGER);
$$;
