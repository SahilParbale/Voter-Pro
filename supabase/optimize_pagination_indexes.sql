-- High-speed pagination & ILIKE search indexes for 50-row paged queries
-- Run once in Supabase SQL Editor:
-- https://supabase.com/dashboard/project/wqmemdlmamqojtmzcoja/sql/new

CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Fast default 50-row ordering & keyset/offset paging
CREATE INDEX IF NOT EXISTS idx_voters_slnoinpart ON public.voters(slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_age_slno ON public.voters(age, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_gender_age ON public.voters(gender, age, slnoinpart);
CREATE INDEX IF NOT EXISTS idx_voters_special_name ON public.voters(is_special, applicant_full_name) WHERE is_special = true;
CREATE INDEX IF NOT EXISTS idx_voters_voted_status ON public.voters(has_voted, favor_status);

-- Fast substring ILIKE search across 64k+ voters (uses pg_trgm GIN index instead of full-table scan)
CREATE INDEX IF NOT EXISTS idx_voters_fullname_trgm ON public.voters USING GIN (applicant_full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_fullname_l1_trgm ON public.voters USING GIN (applicant_full_name_l1 gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_epic_trgm ON public.voters USING GIN (epic_number gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_trgm ON public.voters USING GIN (v_address gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_voters_addr_l1_trgm ON public.voters USING GIN (v_address_l1 gin_trgm_ops);

ANALYZE public.voters;
