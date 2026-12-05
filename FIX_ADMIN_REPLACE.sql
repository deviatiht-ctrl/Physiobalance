-- ============================================================
-- FIX ADMIN ACCESS - USE CREATE OR REPLACE (NO DROP)
-- Run this ENTIRE script in Supabase SQL Editor
-- ============================================================

-- STEP 1: Replace physiobalance_is_admin() function (NO DROP - keeps dependencies)
CREATE OR REPLACE FUNCTION public.physiobalance_is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
DECLARE
    user_email TEXT;
    user_role TEXT;
BEGIN
    -- Get current user email from JWT
    user_email := COALESCE(auth.jwt() ->> 'email', '');
    
    -- Get role from physiobalance_profiles table
    SELECT role INTO user_role
    FROM physiobalance_profiles
    WHERE id = auth.uid();
    
    -- Return TRUE if admin (either by email OR by role)
    RETURN user_email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht')
        OR user_role = 'admin';
END;
$$;

-- STEP 2: Fix RLS policies - recreate admin policies with fresh physiobalance_is_admin()
DROP POLICY IF EXISTS "reservations_admin_all" ON physiobalance_reservations;
CREATE POLICY "reservations_admin_all" ON physiobalance_reservations
    FOR ALL 
    TO authenticated
    USING (public.physiobalance_is_admin())
    WITH CHECK (public.physiobalance_is_admin());

DROP POLICY IF EXISTS "profiles_admin_all" ON physiobalance_profiles;
CREATE POLICY "profiles_admin_all" ON physiobalance_profiles
    FOR ALL
    TO authenticated
    USING (public.physiobalance_is_admin())
    WITH CHECK (public.physiobalance_is_admin());

-- STEP 3: Ensure both admins have correct role
UPDATE physiobalance_profiles 
SET role = 'admin'WHERE email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht');

-- STEP 4: Test the function
SELECT 
    'physiobalance_is_admin() returns:' as test,
    public.physiobalance_is_admin() as result;

-- STEP 5: Verify both admins
SELECT id, email, role 
FROM physiobalance_profiles 
WHERE email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht')
ORDER BY email;

-- STEP 6: Count reservations (this number should match for both admins)
SELECT COUNT(*) as total_reservations FROM physiobalance_reservations;
