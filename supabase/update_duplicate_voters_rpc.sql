-- Update duplicate voter detection to match complete normalized full name
-- Run this in Supabase SQL Editor:
-- https://supabase.com/dashboard/project/wqmemdlmamqojtmzcoja/sql/new

CREATE INDEX IF NOT EXISTS idx_voters_fullname_norm
  ON public.voters (LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')));

CREATE OR REPLACE FUNCTION public.get_duplicate_voters()
RETURNS SETOF public.voters
LANGUAGE SQL
SECURITY DEFINER
STABLE
AS $$
  SELECT v.*
  FROM public.voters v
  INNER JOIN (
    SELECT LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')) AS norm_name
    FROM public.voters
    WHERE applicant_full_name IS NOT NULL AND TRIM(applicant_full_name) != ''
    GROUP BY LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g'))
    HAVING COUNT(*) > 1
  ) dup ON LOWER(REGEXP_REPLACE(TRIM(v.applicant_full_name), '\s+', ' ', 'g')) = dup.norm_name
  ORDER BY LOWER(REGEXP_REPLACE(TRIM(v.applicant_full_name), '\s+', ' ', 'g')), v.part_no, v.slnoinpart;
$$;

CREATE OR REPLACE FUNCTION public.get_vote_completion_stats()
RETURNS JSON
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  family_total INT;
  family_completed INT;
  duplicate_total INT;
  duplicate_completed INT;
  special_total INT;
  special_completed INT;
  worker_total INT;
  worker_completed INT;
BEGIN
  WITH normalized_voters AS (
    SELECT
      part_no,
      (regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'))[
        array_length(regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'), 1)
      ] AS last_name,
      favor_status,
      REGEXP_REPLACE(TRANSLATE(house_number, '०१२३४५६७८९', '0123456789'), '\D', '', 'g') AS norm_house_no
    FROM public.voters
  ),
  family_groups AS (
    SELECT
      COUNT(*) AS member_count,
      COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) AS voted_count
    FROM normalized_voters
    WHERE norm_house_no IS NOT NULL AND norm_house_no != ''
    GROUP BY part_no, norm_house_no, last_name
    HAVING COUNT(*) > 1
  )
  SELECT
    COALESCE(SUM(member_count), 0),
    COALESCE(SUM(voted_count), 0)
  INTO family_total, family_completed
  FROM family_groups;

  SELECT
    COUNT(*),
    COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
  INTO special_total, special_completed
  FROM public.voters
  WHERE is_special = true;

  SELECT
    COUNT(*),
    COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
  INTO worker_total, worker_completed
  FROM public.voters
  WHERE party_worker IS NOT NULL AND party_worker != '';

  WITH dup_groups AS (
    SELECT
      LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g')) AS norm_name,
      COUNT(*) AS cnt,
      COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) AS voted_cnt
    FROM public.voters
    WHERE applicant_full_name IS NOT NULL AND TRIM(applicant_full_name) != ''
    GROUP BY LOWER(REGEXP_REPLACE(TRIM(applicant_full_name), '\s+', ' ', 'g'))
    HAVING COUNT(*) > 1
  )
  SELECT
    COALESCE(SUM(cnt), 0),
    COALESCE(SUM(voted_cnt), 0)
  INTO duplicate_total, duplicate_completed
  FROM dup_groups;

  RETURN json_build_object(
    'family', json_build_object('total', COALESCE(family_total, 0), 'completed', COALESCE(family_completed, 0)),
    'duplicate', json_build_object('total', COALESCE(duplicate_total, 0), 'completed', COALESCE(duplicate_completed, 0)),
    'special', json_build_object('total', COALESCE(special_total, 0), 'completed', COALESCE(special_completed, 0)),
    'party_worker', json_build_object('total', COALESCE(worker_total, 0), 'completed', COALESCE(worker_completed, 0))
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_duplicate_voters() TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_vote_completion_stats() TO anon, authenticated, service_role;
NOTIFY pgrst, 'reload schema';
