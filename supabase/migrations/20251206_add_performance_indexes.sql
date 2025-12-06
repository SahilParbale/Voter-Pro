-- Add indexes to improve performance of Address and House Number wise views

-- Index for House Number (used in get_house_number_counts and filtering)
CREATE INDEX IF NOT EXISTS idx_voters_house_number ON voters(house_number);

-- Indexes for Address (used in get_address_counts and filtering)
CREATE INDEX IF NOT EXISTS idx_voters_v_address ON voters(v_address);
CREATE INDEX IF NOT EXISTS idx_voters_v_address_l1 ON voters(v_address_l1);

-- Composite index for Part No + Serial No (often used for sorting/lookup)
CREATE INDEX IF NOT EXISTS idx_voters_part_serial ON voters(part_no, slnoinpart);
