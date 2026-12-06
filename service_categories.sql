-- =============================================
-- Physio Balance — Service Categories Table
-- Run this in Supabase SQL Editor
-- =============================================

CREATE TABLE IF NOT EXISTS physiobalance_service_categories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  slug TEXT NOT NULL UNIQUE,
  label TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE physiobalance_service_categories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read active categories" ON physiobalance_service_categories;
DROP POLICY IF EXISTS "Auth can manage categories" ON physiobalance_service_categories;

CREATE POLICY "Public can read active categories"
  ON physiobalance_service_categories FOR SELECT USING (is_active = true);

CREATE POLICY "Auth can manage categories"
  ON physiobalance_service_categories FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Seed Physio Balance categories (2 types principaux)
INSERT INTO physiobalance_service_categories (slug, label, sort_order) VALUES
  ('massage-relaxant', 'Massage Relaxant', 1),
  ('wood-therapy', 'Wood Therapy', 2)
ON CONFLICT (slug) DO UPDATE SET
  label = EXCLUDED.label,
  sort_order = EXCLUDED.sort_order,
  is_active = true;
