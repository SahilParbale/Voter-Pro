-- Create a function to get house numbers filtered by AC number (part_no)
CREATE OR REPLACE FUNCTION get_house_number_counts_by_ac(p_part_no text DEFAULT NULL)
RETURNS TABLE (
  house_number text,
  count bigint
)
LANGUAGE sql
AS $$
  SELECT * FROM (
    SELECT
      CASE 
        WHEN house_number IS NULL OR TRIM(house_number) = '' THEN 'Others'
        ELSE TRIM(house_number)
      END as house_number,
      COUNT(*) as count
    FROM voters
    WHERE 
      CASE 
        WHEN p_part_no IS NULL THEN TRUE
        ELSE part_no = p_part_no
      END
    GROUP BY 1
  ) t
  ORDER BY 
    CASE WHEN house_number = 'Others' THEN 1 ELSE 0 END,
    count DESC;
$$;
