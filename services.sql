-- =============================================
-- Physio Balance — Services Table
-- Run this in Supabase SQL Editor
-- =============================================
-- SAFE: Works for both fresh install AND existing table

CREATE TABLE IF NOT EXISTS physiobalance_services (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  category TEXT NOT NULL DEFAULT 'orthopedie',
  duration TEXT NOT NULL DEFAULT '60 min',
  price_usd NUMERIC(10,2) NOT NULL DEFAULT 0,
  price_htg NUMERIC(12,2) NOT NULL DEFAULT 0,
  image_url TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  is_featured BOOLEAN NOT NULL DEFAULT false,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'physiobalance_services' AND column_name = 'is_featured') THEN
    ALTER TABLE physiobalance_services ADD COLUMN is_featured BOOLEAN NOT NULL DEFAULT false;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'physiobalance_services' AND column_name = 'description') THEN
    ALTER TABLE physiobalance_services ADD COLUMN description TEXT DEFAULT '';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'physiobalance_services' AND column_name = 'sort_order') THEN
    ALTER TABLE physiobalance_services ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0;
  END IF;
END
$$;

ALTER TABLE physiobalance_services ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can read active services" ON physiobalance_services;
DROP POLICY IF EXISTS "Authenticated users can read all services" ON physiobalance_services;
DROP POLICY IF EXISTS "Authenticated users can insert services" ON physiobalance_services;
DROP POLICY IF EXISTS "Authenticated users can update physiobalance_services" ON physiobalance_services;
DROP POLICY IF EXISTS "Authenticated users can delete services" ON physiobalance_services;

CREATE POLICY "Public can read active services"
  ON physiobalance_services FOR SELECT
  USING (is_active = true);

CREATE POLICY "Authenticated users can read all services"
  ON physiobalance_services FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Authenticated users can insert services"
  ON physiobalance_services FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Authenticated users can update physiobalance_services"
  ON physiobalance_services FOR UPDATE
  TO authenticated
  USING (true)
  WITH CHECK (true);

CREATE POLICY "Authenticated users can delete services"
  ON physiobalance_services FOR DELETE
  TO authenticated
  USING (true);

CREATE OR REPLACE FUNCTION physiobalance_update_services_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS services_updated_at ON physiobalance_services;
CREATE TRIGGER services_updated_at
  BEFORE UPDATE ON physiobalance_services
  FOR EACH ROW
  EXECUTE FUNCTION physiobalance_update_services_updated_at();

INSERT INTO physiobalance_services (name, description, category, duration, price_usd, price_htg, is_active, is_featured, sort_order)
SELECT * FROM (VALUES
  ('Massage Relaxant', 'Séance individuelle de massage relaxant complet aux huiles apaisantes pour libérer les tensions musculaires et favoriser une détente profonde.', 'massage-relaxant', '60 min', 40::NUMERIC, 5200::NUMERIC, true, true, 1),
  ('Spécial 3 Séances — Massage Relaxant', 'Offre spéciale de 3 séances de massage relaxant pour un relâchement musculaire durable et un apaisement complet du corps (100 $ USD au lieu de 120 $ USD).', 'massage-relaxant', '3 séances', 100::NUMERIC, 13000::NUMERIC, true, true, 2),
  ('Massage Amincissant — Forfait 6 Séances', 'Cure amincissante et remodelante de 6 séances incluant : Madérothérapie, Lipocavitation, Vacuum, Sauna Thérapie et Lipolaser.', 'wood-therapy', '6 séances', 150::NUMERIC, 19500::NUMERIC, true, true, 3),
  ('Massage Amincissant — Forfait 12 Séances', 'Programme intensif de 12 séances incluant : Madérothérapie, Lipocavitation, Vacuum, Sauna Thérapie et Lipolaser pour des résultats optimaux.', 'wood-therapy', '12 séances', 300::NUMERIC, 39000::NUMERIC, true, true, 4)
) AS seed(name, description, category, duration, price_usd, price_htg, is_active, is_featured, sort_order)
WHERE NOT EXISTS (SELECT 1 FROM physiobalance_services LIMIT 1);
