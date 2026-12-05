-- ============================================================
-- STEP 1: Check what role contact@physiobalance.ht has
-- ============================================================
SELECT id, email, role FROM physiobalance_profiles 
WHERE email = 'contact@physiobalance.ht';

-- ============================================================
-- STEP 2: Check total reservations in the database
-- ============================================================
SELECT COUNT(*) as total_reservations FROM physiobalance_reservations;

-- ============================================================
-- STEP 3: Check current physiobalance_is_admin() function definition
-- ============================================================
SELECT prosrc FROM pg_proc WHERE proname = 'is_admin';

-- ============================================================
-- STEP 4: Check RLS policies on physiobalance_reservations table
-- ============================================================
SELECT policyname, cmd, qual 
FROM pg_policies 
WHERE tablename = 'reservations';
