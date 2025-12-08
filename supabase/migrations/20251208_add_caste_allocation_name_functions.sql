-- Create optimized RPC function to get last names with counts for caste allocation
-- This is simpler than get_lastname_counts as it doesn't need part_no grouping
DROP FUNCTION IF EXISTS get_last_names_with_counts();

CREATE OR REPLACE FUNCTION get_last_names_with_counts()
RETURNS TABLE (
  last_name TEXT,
  count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  WITH extracted_names AS (
    SELECT 
      COALESCE(
        NULLIF(TRIM(SPLIT_PART(applicant_full_name, ' ', 
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(applicant_full_name, ' '), 1), 1)
        )), ''),
        NULLIF(TRIM(SPLIT_PART(applicant_full_name_l1, ' ', 
          GREATEST(ARRAY_LENGTH(STRING_TO_ARRAY(applicant_full_name_l1, ' '), 1), 1)
        )), '')
      ) as extracted_last_name
    FROM voters
  )
  SELECT 
    extracted_last_name as last_name,
    COUNT(*) as count
  FROM extracted_names
  WHERE extracted_last_name IS NOT NULL AND extracted_last_name != ''
  GROUP BY extracted_last_name
  ORDER BY count DESC;
$$;
