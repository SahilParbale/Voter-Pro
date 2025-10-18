-- Add has_voted column to voters table
ALTER TABLE public.voters 
ADD COLUMN IF NOT EXISTS has_voted BOOLEAN DEFAULT FALSE;

-- Update existing voters to set has_voted based on favor_status
UPDATE public.voters 
SET has_voted = CASE 
  WHEN favor_status = 'voted' THEN TRUE
  ELSE FALSE
END
WHERE has_voted IS NULL;
