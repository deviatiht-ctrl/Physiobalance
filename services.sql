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
  ('Bilan & Évaluation Kinésithérapeutique', 'Analyse posturale complète, tests articulaires et élaboration de votre plan de rééducation personnalisé.', 'orthopedie', '60 min', 65::NUMERIC, 8500::NUMERIC, true, true, 1),
  ('Séance de Physiothérapie Orthopédique', 'Rééducation ciblée du dos, des cervicales, des épaules ou des genoux pour restaurer mobilité et force.', 'orthopedie', '60 min', 75::NUMERIC, 9500::NUMERIC, true, true, 2),
  ('Thérapie Manuelle & Ostéo-Articulaire', 'Mobilisations douces, relâchement myofascial et décompression vertébrale pour soulager les tensions.', 'therapie-manuelle', '60 min', 85::NUMERIC, 11000::NUMERIC, true, true, 3),
  ('Rééducation Sportive & Récupération', 'Prise en charge des blessures musculaires, récupération active et prévention des récidives.', 'sport', '75 min', 95::NUMERIC, 12500::NUMERIC, true, false, 4),
  ('Massage Thérapeutique Neuro-Musculaire', 'Détente profonde des chaînes musculaires par pressions progressives et étirements assistés.', 'relaxation', '60 min', 80::NUMERIC, 10500::NUMERIC, true, false, 5),
  ('Drainage Lymphatique Clinique', 'Technique douce et rythmée visant à réduire les œdèmes, stimuler la circulation et apaiser le corps.', 'relaxation', '75 min', 90::NUMERIC, 11500::NUMERIC, true, false, 6),
  ('Forfait Rééducation 5 Séances', 'Programme structuré de 5 séances de physiothérapie et suivi évolutif.', 'forfaits', '5 séances', 340::NUMERIC, 44000::NUMERIC, true, false, 7),
  ('Programme Mobilité & Posture (10 Séances)', 'Accompagnement complet sur 10 séances pour correction posturale et autonomie durable.', 'forfaits', '10 séances', 640::NUMERIC, 82000::NUMERIC, true, false, 8)
) AS seed(name, description, category, duration, price_usd, price_htg, is_active, is_featured, sort_order)
WHERE NOT EXISTS (SELECT 1 FROM physiobalance_services LIMIT 1);
