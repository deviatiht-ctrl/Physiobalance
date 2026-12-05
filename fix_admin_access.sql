-- ============================================================
-- Physio Balance - FIX ADMIN ACCESS
-- Execute this ENTIRE script in Supabase SQL Editor
-- ============================================================

-- STEP 1: Update physiobalance_is_admin() function to check profiles table
CREATE OR REPLACE FUNCTION public.physiobalance_is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT 
    COALESCE(auth.jwt() ->> 'email', '') = ANY(ARRAY[
      'laurorejeanclarens0@gmail.com',
      'contact@physiobalance.ht'])
    OR
    EXISTS (
      SELECT 1 FROM physiobalance_profiles 
      WHERE id = auth.uid() 
      AND role = 'admin');
$$;

-- STEP 2: Give contact@physiobalance.ht admin role in profiles
UPDATE physiobalance_profiles 
SET role = 'admin'WHERE email = 'contact@physiobalance.ht';

-- STEP 3: Give laurorejeanclarens0@gmail.com admin role
UPDATE physiobalance_profiles 
SET role = 'admin'WHERE email = 'laurorejeanclarens0@gmail.com';

-- STEP 4: Verify - show both admins
SELECT id, email, full_name, role FROM physiobalance_profiles 
WHERE email IN (
  'laurorejeanclarens0@gmail.com',
  'contact@physiobalance.ht'
);
