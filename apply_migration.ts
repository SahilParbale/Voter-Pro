import { createClient } from '@supabase/supabase-js';
import fs from 'fs';
import path from 'path';
import dotenv from 'dotenv';

// Load environment variables
dotenv.config();

const supabaseUrl = process.env.VITE_SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseKey) {
    console.error('Missing Supabase credentials in .env');
    process.exit(1);
}

const supabase = createClient(supabaseUrl, supabaseKey);

const migrationPath = path.join(__dirname, 'supabase', 'migrations', '20251207_add_get_house_number_counts_by_ac.sql');
const sql = fs.readFileSync(migrationPath, 'utf8');

console.log('Applying migration: 20251207_add_get_house_number_counts_by_ac.sql');
console.log('SQL:', sql);

// Note: Supabase JS client can't execute raw DDL directly
// This script will output the SQL to be run manually in Supabase dashboard
console.log('\n\nPlease run this SQL in your Supabase SQL Editor:');
console.log('https://supabase.com/dashboard/project/dvyachubtlgkpuaumruh/sql/new');
console.log('\n' + sql);
