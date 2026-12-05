-- ============================================
-- Physio Balance - ASSIGNATION DES RENDEZ-VOUS
-- Permet d'assigner une réservation à un employé (prestataire)
-- ============================================

ALTER TABLE physiobalance_reservations
  ADD COLUMN IF NOT EXISTS assigned_employee_id UUID REFERENCES physiobalance_presence_employees(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS assigned_employee_name TEXT,
  ADD COLUMN IF NOT EXISTS assigned_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_reservations_assigned ON physiobalance_reservations(assigned_employee_id);

-- Le portail (anon) doit pouvoir mettre à jour l'assignation depuis l'admin
-- (l'admin est authentifié, mais on garde une policy anon pour cohérence portail).
DROP POLICY IF EXISTS "portal_update_reservations" ON physiobalance_reservations;
CREATE POLICY "portal_update_reservations" ON physiobalance_reservations
  FOR UPDATE TO anon USING (true) WITH CHECK (true);

SELECT 'Colonnes ajoutées à reservations' AS info;
SELECT column_name, data_type FROM information_schema.columns
WHERE table_name = 'physiobalance_reservations'
AND column_name IN ('assigned_employee_id', 'assigned_employee_name', 'assigned_at')
ORDER BY column_name;

-- ============================================
-- Multi-employé & durée de service
-- ============================================
ALTER TABLE physiobalance_reservations
  ADD COLUMN IF NOT EXISTS duration_minutes INTEGER,
  ADD COLUMN IF NOT EXISTS required_employees INTEGER DEFAULT 1;

CREATE TABLE IF NOT EXISTS physiobalance_reservation_employees (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES physiobalance_reservations(id) ON DELETE CASCADE,
  employee_id UUID REFERENCES physiobalance_presence_employees(id) ON DELETE CASCADE,
  employee_name TEXT,
  is_primary BOOLEAN DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(reservation_id, employee_id)
);

CREATE INDEX IF NOT EXISTS idx_reservation_employees_reservation ON physiobalance_reservation_employees(reservation_id);
CREATE INDEX IF NOT EXISTS idx_reservation_employees_employee ON physiobalance_reservation_employees(employee_id);

ALTER TABLE physiobalance_service_sessions
  ADD COLUMN IF NOT EXISTS planned_end_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS planned_duration_minutes INTEGER;

DROP POLICY IF EXISTS "portal_select_reservation_employees" ON physiobalance_reservation_employees;
CREATE POLICY "portal_select_reservation_employees" ON physiobalance_reservation_employees
  FOR SELECT TO anon USING (true);

DROP POLICY IF EXISTS "authenticated_all_reservation_employees" ON physiobalance_reservation_employees;
CREATE POLICY "authenticated_all_reservation_employees" ON physiobalance_reservation_employees
  FOR ALL TO authenticated USING (true) WITH CHECK (true);
