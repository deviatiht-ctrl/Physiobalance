-- =============================================
-- Physio Balance — Prix Head Spa par Type Cheveux
-- Fichye: 03_headspa_prix_cheveux.sql
-- Kouri nan Supabase SQL Editor
-- =============================================
-- LOGIQUE:
--   Admin ajoute yon sèvis Head Spa
--   Li ka defini 4 pri diferan selon kalite cheve a:
--     extra_court, court, large, extra_large
--   Kliyan chwazi tip cheve li → pri kòrèk parèt
-- =============================================

-- Étape 1: Kreye tab prix pa tip cheve (SANS constraint hardcodé)
CREATE TABLE IF NOT EXISTS physiobalance_service_tier_prices (
  id          UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  service_id  UUID NOT NULL REFERENCES physiobalance_services(id) ON DELETE CASCADE,
  hair_type   TEXT NOT NULL,
  label_fr    TEXT NOT NULL,
  hair_length TEXT DEFAULT '',
  price_htg   NUMERIC(12,2) NOT NULL DEFAULT 0,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(service_id, hair_type)
);

-- Retire CHECK constraint si li egziste déjà
DO $$
DECLARE v_con TEXT;
BEGIN
  SELECT constraint_name INTO v_con
  FROM information_schema.table_constraints
  WHERE table_name = 'physiobalance_service_tier_prices'AND constraint_type = 'CHECK';
  IF v_con IS NOT NULL THEN
    EXECUTE format('ALTER TABLE physiobalance_service_tier_prices DROP CONSTRAINT IF EXISTS %I', v_con);
  END IF;
END $$;

-- Étape 2: RLS
ALTER TABLE physiobalance_service_tier_prices ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read hair prices" ON physiobalance_service_tier_prices;
DROP POLICY IF EXISTS "Auth manage hair prices" ON physiobalance_service_tier_prices;

CREATE POLICY "Public read hair prices"
  ON physiobalance_service_tier_prices FOR SELECT USING (true);

CREATE POLICY "Auth manage hair prices"
  ON physiobalance_service_tier_prices FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- Étape 3: Index pou performance
CREATE INDEX IF NOT EXISTS idx_hair_prices_service
  ON physiobalance_service_tier_prices(service_id);

-- Étape 4: Ajoute done demo pou Head Spa Signature (si egziste)
-- Si sèvis la pa egziste, INSERT sa yo ap pa fè anyen (DO NOTHING)
INSERT INTO physiobalance_service_tier_prices (service_id, hair_type, label_fr, price_htg)
SELECT 
  s.id,
  hp.hair_type,
  hp.label_fr,
  hp.price_htg
FROM physiobalance_services s
CROSS JOIN (VALUES
  ('extra_court', 'Extra Court', 3000),
  ('court',       'Court',       4000),
  ('medium',       'medium',       5000),
   ('large',       'Large',       6000),
  ('extra_large', 'Extra Large', 7500)
) AS hp(hair_type, label_fr, price_htg)
WHERE s.name = 'Head Spa Signature'
ON CONFLICT (service_id, hair_type) DO NOTHING;
