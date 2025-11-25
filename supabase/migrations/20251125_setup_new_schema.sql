-- Recreate voters table with new schema matching Excel import
-- Drop existing table if it exists (CAUTION: This deletes all data)
DROP TABLE IF EXISTS public.voters;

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

-- Enable RLS
ALTER TABLE public.voters ENABLE ROW LEVEL SECURITY;

-- Create policy to allow all operations (adjust as needed for production)
CREATE POLICY "Allow all operations on voters" 
ON public.voters 
FOR ALL 
USING (true) 
WITH CHECK (true);

-- Create trigger for automatic timestamp updates
CREATE TRIGGER update_voters_updated_at
BEFORE UPDATE ON public.voters
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();
