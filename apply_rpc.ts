import { createClient } from '@supabase/supabase-js';
import fs from 'fs';
import path from 'path';
import dotenv from 'dotenv';

// Load environment variables from .env file
dotenv.config({ path: path.resolve(__dirname, '.env') });

const supabaseUrl = process.env.VITE_SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY; // Using anon key might not have permissions to create functions. 
// Ideally we need service_role key, but let's check if we have it or if anon works (unlikely for DDL).
// Checking if there is a service role key in env.
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.VITE_SUPABASE_ANON_KEY;

if (!supabaseUrl || !serviceRoleKey) {
    console.error('Missing Supabase URL or Key in .env');
    process.exit(1);
}

const supabase = createClient(supabaseUrl, serviceRoleKey);

const sql = `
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
    -- Using TRANSLATE for Devanagari to English digits normalization
    WITH normalized_voters AS (
        SELECT
            part_no,
            COALESCE(applicant_last_name, applicant_last_name_l1, '') as last_name,
            favor_status,
            REGEXP_REPLACE(TRANSLATE(house_number, '०१२३४५६७८९', '0123456789'), '\\D', '', 'g') as norm_house_no
        FROM voters
    ),
    family_groups AS (
        SELECT
            COUNT(*) as member_count,
            COUNT(CASE WHEN favor_status = 'voted' THEN 1 END) as voted_count
        FROM normalized_voters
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
END;
$$;
`;

// Supabase JS client doesn't support raw SQL execution directly via public API usually.
// But if we are using the postgres connection string or if there is an RPC to run SQL.
// Wait, the user has been running migrations via `supabase db push` which implies they have the CLI.
// The error "Cannot find project ref" means the CLI isn't linked.
// I cannot run DDL via the JS client unless there is a specific function for it or I have direct DB access.
// However, I can try to use the `rpc` method if there is a generic `exec_sql` function, but unlikely.

// ALTERNATIVE: I will ask the user to run the migration or I will try to use the `postgres` node module if available to connect directly if I can find the connection string.
// Let's check .env for DB connection string.

console.log("SQL to run:");
console.log(sql);
`;
