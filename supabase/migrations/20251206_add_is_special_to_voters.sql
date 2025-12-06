-- Add is_special column to voters table
ALTER TABLE voters ADD COLUMN IF NOT EXISTS is_special BOOLEAN DEFAULT FALSE;

-- Create index for faster filtering
CREATE INDEX IF NOT EXISTS idx_voters_is_special ON voters(is_special);
