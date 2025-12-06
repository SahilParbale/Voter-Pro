-- Change slnoinpart to integer for correct numeric sorting
-- First, we need to ensure all values are valid integers. 
-- If there are non-numeric values, this conversion will fail.
-- We can try to cast, or use a safer approach if there's dirty data.

-- Attempt direct conversion (will fail if non-numeric data exists)
ALTER TABLE public.voters 
ALTER COLUMN slnoinpart TYPE INTEGER 
USING slnoinpart::INTEGER;

-- If the above fails due to dirty data, you might need to clean the data first:
-- DELETE FROM public.voters WHERE slnoinpart !~ '^[0-9]+$';
