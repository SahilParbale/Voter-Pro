-- Add party column to voters table
ALTER TABLE public.voters 
ADD COLUMN IF NOT EXISTS party TEXT;

-- Index for better performance on queries filtering by party
CREATE INDEX IF NOT EXISTS idx_voters_party ON public.voters(party);
