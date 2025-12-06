-- Create a function to get unique house numbers and their voter counts
CREATE OR REPLACE FUNCTION get_house_number_counts()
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
    GROUP BY 1
  ) t
  ORDER BY 
    CASE WHEN house_number = 'Others' THEN 1 ELSE 0 END,
    count DESC;
$$;
