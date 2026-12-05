-- Physio Balance — Create page_views table for visitor tracking
-- =============================================

-- Create page_views table
CREATE TABLE IF NOT EXISTS physiobalance_page_views (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  page_url TEXT NOT NULL,
  session_id TEXT,
  ip_address TEXT,
  user_agent TEXT,
  referrer TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on created_at for faster queries
CREATE INDEX IF NOT EXISTS idx_page_views_created_at ON physiobalance_page_views(created_at);

-- Create index on page_url
CREATE INDEX IF NOT EXISTS idx_page_views_url ON physiobalance_page_views(page_url);

-- Enable RLS
ALTER TABLE physiobalance_page_views ENABLE ROW LEVEL SECURITY;

-- Drop policies if they exist
DROP POLICY IF EXISTS "Allow insert page_views" ON physiobalance_page_views;
DROP POLICY IF EXISTS "Allow admin read page_views" ON physiobalance_page_views;

-- Allow anyone to insert (for public tracking)
CREATE POLICY "Allow insert page_views" 
ON physiobalance_page_views FOR INSERT 
WITH CHECK (true);

-- Allow admin to read
CREATE POLICY "Allow admin read page_views" 
ON physiobalance_page_views FOR SELECT 
USING (auth.role() = 'authenticated');

-- Verify table created
SELECT table_name, column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'physiobalance_page_views'ORDER BY ordinal_position;
