-- Fix RLS Policies for HairStyl App
-- This script enables RLS and creates proper policies for all tables

-- =====================================================
-- 1. ENABLE RLS ON ALL TABLES
-- =====================================================

-- Enable RLS on users table
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Enable RLS on onboarding_answers table
ALTER TABLE onboarding_answers ENABLE ROW LEVEL SECURITY;

-- Enable RLS on scans table
ALTER TABLE scans ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- 2. DROP EXISTING POLICIES (if any)
-- =====================================================

-- Drop existing policies on users table
DROP POLICY IF EXISTS "Users can view own data" ON users;
DROP POLICY IF EXISTS "Users can update own data" ON users;
DROP POLICY IF EXISTS "Users can insert own data" ON users;
DROP POLICY IF EXISTS "Users can delete own data" ON users;

-- Drop existing policies on onboarding_answers table
DROP POLICY IF EXISTS "Users can view own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can update own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can insert own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can delete own onboarding data" ON onboarding_answers;

-- Drop existing policies on scans table
DROP POLICY IF EXISTS "Users can view own scans" ON scans;
DROP POLICY IF EXISTS "Users can insert own scans" ON scans;
DROP POLICY IF EXISTS "Users can delete own scans" ON scans;

-- =====================================================
-- 3. CREATE RLS POLICIES FOR USERS TABLE
-- =====================================================

-- Policy for users to view their own data
CREATE POLICY "Users can view own data" ON users
    FOR SELECT USING (auth.uid()::text = id);

-- Policy for users to update their own data
CREATE POLICY "Users can update own data" ON users
    FOR UPDATE USING (auth.uid()::text = id);

-- Policy for users to insert their own data
CREATE POLICY "Users can insert own data" ON users
    FOR INSERT WITH CHECK (auth.uid()::text = id);

-- Policy for users to delete their own data
CREATE POLICY "Users can delete own data" ON users
    FOR DELETE USING (auth.uid()::text = id);

-- =====================================================
-- 4. CREATE RLS POLICIES FOR ONBOARDING_ANSWERS TABLE
-- =====================================================

-- Policy for users to view their own onboarding data
CREATE POLICY "Users can view own onboarding data" ON onboarding_answers
    FOR SELECT USING (auth.uid()::text = id);

-- Policy for users to update their own onboarding data
CREATE POLICY "Users can update own onboarding data" ON onboarding_answers
    FOR UPDATE USING (auth.uid()::text = id);

-- Policy for users to insert their own onboarding data
CREATE POLICY "Users can insert own onboarding data" ON onboarding_answers
    FOR INSERT WITH CHECK (auth.uid()::text = id);

-- Policy for users to delete their own onboarding data
CREATE POLICY "Users can delete own onboarding data" ON onboarding_answers
    FOR DELETE USING (auth.uid()::text = id);

-- =====================================================
-- 5. CREATE RLS POLICIES FOR SCANS TABLE
-- =====================================================

-- Policy for users to view their own scans
CREATE POLICY "Users can view own scans" ON scans
    FOR SELECT USING (auth.uid() = user_id);

-- Policy for users to insert their own scans
CREATE POLICY "Users can insert own scans" ON scans
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Policy for users to delete their own scans
CREATE POLICY "Users can delete own scans" ON scans
    FOR DELETE USING (auth.uid() = user_id);

-- =====================================================
-- 6. VERIFY POLICIES ARE CREATED
-- =====================================================

-- Check if RLS is enabled on all tables
SELECT 
    schemaname,
    tablename,
    rowsecurity
FROM pg_tables 
WHERE tablename IN ('users', 'onboarding_answers', 'scans')
ORDER BY tablename;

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
-- 7. GRANT NECESSARY PERMISSIONS
-- =====================================================

-- Grant usage on schema
GRANT USAGE ON SCHEMA public TO authenticated;

-- Grant permissions on tables
GRANT ALL ON users TO authenticated;
GRANT ALL ON onboarding_answers TO authenticated;
GRANT ALL ON scans TO authenticated;

-- Grant sequence permissions (if using serial IDs)
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- =====================================================
-- 8. TEST QUERIES (Optional - run these to test)
-- =====================================================

-- Test query to check if user can see their own data
-- SELECT * FROM users WHERE id = auth.uid()::text;

-- Test query to check if user can see their own onboarding data
-- SELECT * FROM onboarding_answers WHERE id = auth.uid()::text;

-- Test query to check if user can see their own scans
-- SELECT * FROM scans WHERE user_id = auth.uid();

-- =====================================================
-- NOTES:
-- =====================================================
-- 1. This script assumes your tables have the following structure:
--    - users table: has 'id' column (UUID)
--    - onboarding_answers table: has 'id' column (UUID)
--    - scans table: has 'user_id' column (UUID)
--
-- 2. The policies use auth.uid() to get the current user's ID
--
-- 3. For the users and onboarding_answers tables, we compare auth.uid()::text with id
--    because auth.uid() returns a UUID but your id columns might be text
--
-- 4. For the scans table, we compare auth.uid() directly with user_id
--    because both are UUIDs
--
-- 5. Run this script in your Supabase SQL editor
--
-- 6. After running, test your app to ensure data access works correctly 