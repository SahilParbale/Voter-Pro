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
    -- Family Stats
    -- Use a safer approach for regex and translate to avoid errors on weird data
    WITH normalized_voters AS (
        SELECT
            part_no,
            COALESCE(applicant_last_name, applicant_last_name_l1, '') as last_name,
            favor_status,
            CASE 
                WHEN house_number IS NULL THEN '' 
                ELSE REGEXP_REPLACE(TRANSLATE(house_number, '०१२३४५६७८९', '0123456789'), '\D', '', 'g') 
            END as norm_house_no
        FROM voters
    ),
    family_groups AS (
        SELECT
            COUNT(*) as member_count,
            COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) as voted_count
        FROM normalized_voters
        WHERE last_name != '' -- Exclude empty last names to avoid grouping unrelated people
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

    -- Duplicate Stats
    WITH dup_groups AS (
        SELECT
            applicant_full_name,
            relation_full_name,
            COUNT(*) as cnt,
            COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) as voted_cnt
        FROM voters
        WHERE applicant_full_name IS NOT NULL AND relation_full_name IS NOT NULL
        GROUP BY applicant_full_name, relation_full_name
        HAVING COUNT(*) > 1
    )
    SELECT
        COALESCE(SUM(cnt), 0),
        COALESCE(SUM(voted_cnt), 0)
    INTO duplicate_total, duplicate_completed
    FROM dup_groups;

    RETURN json_build_object(
        'family', json_build_object('total', family_total, 'completed', family_completed),
        'duplicate', json_build_object('total', duplicate_total, 'completed', duplicate_completed),
        'special', json_build_object('total', special_total, 'completed', special_completed),
        'party_worker', json_build_object('total', worker_total, 'completed', worker_completed)
    );
EXCEPTION WHEN OTHERS THEN
    -- Return zeros on error instead of failing completely, for debugging
    RETURN json_build_object(
        'family', json_build_object('total', 0, 'completed', 0),
        'duplicate', json_build_object('total', 0, 'completed', 0),
        'special', json_build_object('total', 0, 'completed', 0),
        'party_worker', json_build_object('total', 0, 'completed', 0),
        'error', SQLERRM
    );
END;
$$;
