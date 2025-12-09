-- Drop the old queries table if it exists (with wrong schema)
DROP TABLE IF EXISTS public.queries CASCADE;

-- Create queries table to store user queries/searches
CREATE TABLE public.queries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.admins(id) ON DELETE CASCADE,
    user_name TEXT,
    title TEXT NOT NULL,
    category TEXT NOT NULL,
    priority TEXT,
    description TEXT NOT NULL,
    status TEXT DEFAULT 'Under Review',
    response TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better query performance
CREATE INDEX idx_queries_user_id ON public.queries(user_id);
CREATE INDEX idx_queries_category ON public.queries(category);
CREATE INDEX idx_queries_priority ON public.queries(priority);
CREATE INDEX idx_queries_status ON public.queries(status);
CREATE INDEX idx_queries_created_at ON public.queries(created_at DESC);

-- Add updated_at trigger
CREATE OR REPLACE FUNCTION update_queries_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_queries_updated_at
    BEFORE UPDATE ON public.queries
    FOR EACH ROW
    EXECUTE FUNCTION update_queries_updated_at();

-- Add RLS (Row Level Security) policies
ALTER TABLE public.queries ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only see their own queries
CREATE POLICY queries_select_own
    ON public.queries
    FOR SELECT
    USING (user_id = auth.uid());

-- Policy: Users can insert their own queries
CREATE POLICY queries_insert_own
    ON public.queries
    FOR INSERT
    WITH CHECK (user_id = auth.uid());

-- Policy: Users can update their own queries
CREATE POLICY queries_update_own
    ON public.queries
    FOR UPDATE
    USING (user_id = auth.uid());

-- Policy: Users can delete their own queries
CREATE POLICY queries_delete_own
    ON public.queries
    FOR DELETE
    USING (user_id = auth.uid());

-- Add helpful comment
COMMENT ON TABLE public.queries IS 'Stores user queries for support and feature requests';
