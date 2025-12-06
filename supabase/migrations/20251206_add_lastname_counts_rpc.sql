-- Drop existing function if it exists
DROP FUNCTION IF EXISTS get_lastname_counts();

-- Create RPC function to get last name counts efficiently
CREATE OR REPLACE FUNCTION get_lastname_counts()
RETURNS TABLE (
  last_name TEXT,
  last_name_en TEXT,
  last_name_mr TEXT,
  part_no TEXT,
  voter_count BIGINT
) 
LANGUAGE SQL
STABLE
AS $$
  WITH name_data AS (
    SELECT 
      -- Extract last name (last word) from full name
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, applicant_full_name_l1, ''), ' ', 
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(COALESCE(applicant_full_name, applicant_full_name_l1, ''), ' '), 1),
          1
        )
      )) as last_name,
      TRIM(SPLIT_PART(COALESCE(applicant_full_name_l1, ''), ' ',
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(COALESCE(applicant_full_name_l1, ''), ' '), 1),
          1
        )
      )) as last_name_en,
      TRIM(SPLIT_PART(COALESCE(applicant_full_name, ''), ' ',
        GREATEST(
          ARRAY_LENGTH(STRING_TO_ARRAY(COALESCE(applicant_full_name, ''), ' '), 1),
          1
        )
      )) as last_name_mr,
      part_no
    FROM voters
    WHERE COALESCE(applicant_full_name, applicant_full_name_l1, '') != ''
  )
  SELECT 
    LOWER(last_name) as last_name,
    last_name_en,
    last_name_mr,
    part_no,
    COUNT(*) as voter_count
  FROM name_data
  WHERE last_name != ''
  GROUP BY LOWER(last_name), last_name_en, last_name_mr, part_no
  ORDER BY voter_count DESC;
$$;
