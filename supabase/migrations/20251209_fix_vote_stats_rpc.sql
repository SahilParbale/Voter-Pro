CREATE OR REPLACE FUNCTION get_vote_completion_stats()
RETURNS JSON
LANGUAGE plpgsql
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
    -- Family Stats (Grouping by part_no, normalized house_number, last_name)
    -- Fixed: Removed reference to missing 'applicant_last_name' column. 
    -- Now extracts last name exclusively from full name fields.
    WITH normalized_voters AS (
        SELECT
            part_no,
            -- Extract last name from full name by taking the last part after splitting by space
            (regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'))[array_length(regexp_split_to_array(trim(COALESCE(applicant_full_name, applicant_full_name_l1, '')), '\s+'), 1)] as last_name,
            favor_status,
            REGEXP_REPLACE(TRANSLATE(house_number, '०१२३४५६७८९', '0123456789'), '\D', '', 'g') as norm_house_no
        FROM voters
    ),
    family_groups AS (
        SELECT
            COUNT(*) as member_count,
            COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) as voted_count
        FROM normalized_voters
        -- Ensure we don't group empty house numbers unless they are explicitly grouped in source
        WHERE norm_house_no IS NOT NULL AND norm_house_no != ''
        GROUP BY part_no, norm_house_no, last_name
        HAVING COUNT(*) > 1
    )
    SELECT
        COALESCE(SUM(member_count), 0),
        COALESCE(SUM(voted_count), 0)
    INTO family_total, family_completed
    FROM family_groups;

    -- Special Stats
    SELECT
        COUNT(*),
        COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
    INTO special_total, special_completed
    FROM voters
    WHERE is_special = true;

    -- Party Worker Stats
    SELECT
        COUNT(*),
        COUNT(CASE WHEN favor_status = 'voted' THEN 1 END)
    INTO worker_total, worker_completed
    FROM voters
    WHERE party_worker IS NOT NULL AND party_worker != '';

    -- Duplicate Stats (Grouping by applicant_full_name and relation_full_name)
    WITH dup_groups AS (
        SELECT
            applicant_full_name,
            relation_full_name,
            COUNT(*) as cnt,
            COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) as voted_cnt
        FROM voters
        WHERE applicant_full_name IS NOT NULL AND applicant_full_name != ''
        GROUP BY applicant_full_name, relation_full_name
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
