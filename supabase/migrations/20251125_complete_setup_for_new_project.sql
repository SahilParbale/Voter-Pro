-- Complete Setup for New Project (VoterSearch)
-- This script creates all necessary tables and functions for the new database.

-- 1. Helper Functions
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- 2. Voters Table (New Schema based on Excel)
CREATE TABLE public.voters (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  
  -- Columns from Excel
  slnoinpart TEXT, -- Serial No
  epic_number TEXT, -- EPIC No
  applicant_full_name TEXT, -- Candidate Name (Marathi)
  applicant_full_name_l1 TEXT, -- Candidate Name_Eng (English)
  relation_full_name TEXT, -- Relation Name (Marathi)
  relation_full_name_l1 TEXT, -- Relation Name_Eng (English)
  relation_type TEXT, -- Relation Type
  house_number TEXT, -- House No
  age INTEGER, -- Age
  gender TEXT, -- Gender
  v_address TEXT, -- Address
  ac_no TEXT, -- AC No
  part_no TEXT, -- Part No
  new_sr_no TEXT, -- New Sr No (Added based on Excel)

  -- System / App Columns
  mobile_number TEXT,
  party_worker TEXT,
  caste TEXT,
  nagar TEXT,
  society TEXT,
  role TEXT,
  is_dead BOOLEAN DEFAULT FALSE,
  birthday DATE,
  education TEXT,
  profession TEXT,
  visited_by TEXT,
  survey_status TEXT DEFAULT 'pending',
  whatsapp_status TEXT,
  favor_status TEXT,
  has_voted BOOLEAN DEFAULT FALSE,

  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

ALTER TABLE public.voters ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow all operations on voters" 
ON public.voters 
FOR ALL 
USING (true) 
WITH CHECK (true);

CREATE TRIGGER update_voters_updated_at
BEFORE UPDATE ON public.voters
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- 3. Admins Table (From previous schema)
CREATE TABLE public.admins (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  mobile_number TEXT NOT NULL,
  email TEXT,
  activation_key TEXT NOT NULL,
  last_login TIMESTAMP WITH TIME ZONE DEFAULT now(),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

ALTER TABLE public.admins ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can read admins" 
ON public.admins 
FOR SELECT 
USING (true);

CREATE POLICY "Authenticated users can insert admins" 
ON public.admins 
FOR INSERT 
WITH CHECK (true);

CREATE POLICY "Authenticated users can update admins" 
ON public.admins 
FOR UPDATE 
USING (true);

CREATE TRIGGER update_admins_updated_at
BEFORE UPDATE ON public.admins
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- 4. Party Workers Table (From previous schema)
CREATE TABLE public.party_workers (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  mobile TEXT NOT NULL,
  email TEXT,
  address TEXT,
  allocation_area TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

ALTER TABLE public.party_workers ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can manage party workers" 
ON public.party_workers 
FOR ALL 
USING (auth.role() = 'authenticated');

CREATE TRIGGER update_party_workers_updated_at
BEFORE UPDATE ON public.party_workers
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();
