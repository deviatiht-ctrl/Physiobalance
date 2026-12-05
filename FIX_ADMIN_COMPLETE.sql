-- ============================================================
-- FIX ADMIN ACCESS - COMPLETE SOLUTION
-- Run this ENTIRE script in Supabase SQL Editor
-- ============================================================

-- STEP 1: Delete and recreate physiobalance_is_admin() function properly
DROP FUNCTION IF EXISTS public.physiobalance_is_admin();

CREATE FUNCTION public.physiobalance_is_admin()
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
DECLARE
    user_email TEXT;
    user_role TEXT;
BEGIN
    -- Get current user email
    user_email := COALESCE(auth.jwt() ->> 'email', '');
    
    -- Get role from physiobalance_profiles table
    SELECT role INTO user_role
    FROM physiobalance_profiles
    WHERE id = auth.uid();
    
    -- Debug: uncomment to see what's happening
    -- RAISE NOTICE 'Email: %, Role: %', user_email, user_role;
    
    -- Return TRUE if admin (either by email or by role)
    RETURN user_email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht')
        OR user_role = 'admin';
END;
$$;

-- STEP 2: Fix RLS policies on physiobalance_reservations table - recreate admin policy
DROP POLICY IF EXISTS "reservations_admin_all" ON physiobalance_reservations;

CREATE POLICY "reservations_admin_all" ON physiobalance_reservations
    FOR ALL 
    TO authenticated
    USING (public.physiobalance_is_admin())
    WITH CHECK (public.physiobalance_is_admin());

-- STEP 3: Fix RLS policies on physiobalance_profiles table - allow admin to see all
DROP POLICY IF EXISTS "profiles_admin_all" ON physiobalance_profiles;

CREATE POLICY "profiles_admin_all" ON physiobalance_profiles
    FOR ALL
    TO authenticated
    USING (public.physiobalance_is_admin())
    WITH CHECK (public.physiobalance_is_admin());

-- STEP 4: Ensure both admins have correct role
UPDATE physiobalance_profiles 
SET role = 'admin'WHERE email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht');

-- STEP 5: Test the function - this should return TRUE for both admins
SELECT 
    'Test physiobalance_is_admin() function' as test,
    public.physiobalance_is_admin() as is_current_user_admin;

-- STEP 6: Verify both admins exist with correct role
SELECT id, email, role, created_at 
FROM physiobalance_profiles 
WHERE email IN ('laurorejeanclarens0@gmail.com', 'contact@physiobalance.ht')
ORDER BY email;

-- STEP 7: Count total reservations (admins should see this number)
SELECT COUNT(*) as total_reservations FROM physiobalance_reservations;
