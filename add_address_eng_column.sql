-- Add new column for English Address
ALTER TABLE public.voters 
ADD COLUMN IF NOT EXISTS v_address_l1 TEXT;

-- Comment on the column for clarity
COMMENT ON COLUMN public.voters.v_address_l1 IS 'Address in English (from Excel column "Address Eng")';
