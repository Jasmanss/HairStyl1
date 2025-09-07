-- RLS Diagnostic Script for HairStyl App
-- Run this to check the current state of your RLS policies

-- =====================================================
-- 1. CHECK TABLE STRUCTURE
-- =====================================================

-- Check if tables exist and their structure
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns 
WHERE table_name IN ('users', 'onboarding_answers', 'scans')
ORDER BY table_name, ordinal_position;

-- =====================================================
-- 2. CHECK RLS STATUS
-- =====================================================

-- Check if RLS is enabled on tables
SELECT 
    schemaname,
    tablename,
    rowsecurity as "RLS Enabled"
FROM pg_tables 
WHERE tablename IN ('users', 'onboarding_answers', 'scans')
ORDER BY tablename;

-- =====================================================
-- 3. CHECK EXISTING POLICIES
-- =====================================================

-- Check all policies on our tables
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies 
WHERE tablename IN ('users', 'onboarding_answers', 'scans')
ORDER BY tablename, policyname;

-- =====================================================
-- 4. CHECK PERMISSIONS
-- =====================================================

-- Check table permissions
SELECT 
    table_name,
    privilege_type,
    grantee
FROM information_schema.table_privileges 
WHERE table_name IN ('users', 'onboarding_answers', 'scans')
ORDER BY table_name, privilege_type;

-- =====================================================
-- 5. CHECK AUTH.USERS TABLE
-- =====================================================

-- Check if auth.users table has RLS enabled
SELECT 
    schemaname,
    tablename,
    rowsecurity as "RLS Enabled"
FROM pg_tables 
WHERE schemaname = 'auth' AND tablename = 'users';

-- Check auth.users policies
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies 
WHERE schemaname = 'auth' AND tablename = 'users'
ORDER BY policyname;

-- =====================================================
-- 6. TEST QUERIES (Run these as an authenticated user)
-- =====================================================

-- Test if you can see your own user data
-- SELECT * FROM users WHERE id = auth.uid()::text;

-- Test if you can see your own onboarding data
-- SELECT * FROM onboarding_answers WHERE id = auth.uid()::text;

-- Test if you can see your own scans
-- SELECT * FROM scans WHERE user_id = auth.uid();

-- =====================================================
-- 7. COMMON ISSUES AND SOLUTIONS
-- =====================================================

-- If you see "No user data found" errors, it usually means:
-- 1. RLS is enabled but no policies exist
-- 2. Policies exist but don't match the data format
-- 3. User is not properly authenticated
-- 4. Data types don't match (UUID vs text)

-- To fix:
-- 1. Run the fix_rls_policies_updated.sql script
-- 2. Make sure user is authenticated
-- 3. Check that data types match between auth.uid() and your table columns
-- 4. Verify policies are created correctly using the queries above

-- =====================================================
-- 8. QUICK FIX COMMANDS
-- =====================================================

-- If you need to quickly disable RLS for testing (NOT recommended for production):
-- ALTER TABLE users DISABLE ROW LEVEL SECURITY;
-- ALTER TABLE onboarding_answers DISABLE ROW LEVEL SECURITY;
-- ALTER TABLE scans DISABLE ROW LEVEL SECURITY;

-- To re-enable RLS:
-- ALTER TABLE users ENABLE ROW LEVEL SECURITY;
-- ALTER TABLE onboarding_answers ENABLE ROW LEVEL SECURITY;
-- ALTER TABLE scans ENABLE ROW LEVEL SECURITY; 