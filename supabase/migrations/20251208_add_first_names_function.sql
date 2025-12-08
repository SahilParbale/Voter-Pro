-- Create optimized RPC function to get first names with counts for caste allocation
DROP FUNCTION IF EXISTS get_first_names_with_counts();

CREATE OR REPLACE FUNCTION get_first_names_with_counts()
RETURNS TABLE (
  first_name TEXT,
  count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  WITH extracted_names AS (
    SELECT 
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, applicant_full_name_l1, ''), ' ', 1)) as extracted_first_name
    FROM voters
  )
  SELECT 
    extracted_first_name as first_name,
    COUNT(*) as count
  FROM extracted_names
  WHERE extracted_first_name IS NOT NULL AND extracted_first_name != ''
  GROUP BY extracted_first_name
  ORDER BY count DESC;
$$;
