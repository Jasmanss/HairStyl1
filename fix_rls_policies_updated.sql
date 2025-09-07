-- Updated Fix RLS Policies for HairStyl App
-- This script handles both UUID and text ID formats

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

-- Policy for users to view their own data (handles both UUID and text)
CREATE POLICY "Users can view own data" ON users
    FOR SELECT USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to update their own data (handles both UUID and text)
CREATE POLICY "Users can update own data" ON users
    FOR UPDATE USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to insert their own data (handles both UUID and text)
CREATE POLICY "Users can insert own data" ON users
    FOR INSERT WITH CHECK (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to delete their own data (handles both UUID and text)
CREATE POLICY "Users can delete own data" ON users
    FOR DELETE USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- =====================================================
-- 4. CREATE RLS POLICIES FOR ONBOARDING_ANSWERS TABLE
-- =====================================================

-- Policy for users to view their own onboarding data (handles both UUID and text)
CREATE POLICY "Users can view own onboarding data" ON onboarding_answers
    FOR SELECT USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to update their own onboarding data (handles both UUID and text)
CREATE POLICY "Users can update own onboarding data" ON onboarding_answers
    FOR UPDATE USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to insert their own onboarding data (handles both UUID and text)
CREATE POLICY "Users can insert own onboarding data" ON onboarding_answers
    FOR INSERT WITH CHECK (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- Policy for users to delete their own onboarding data (handles both UUID and text)
CREATE POLICY "Users can delete own onboarding data" ON onboarding_answers
    FOR DELETE USING (
        auth.uid()::text = id OR 
        auth.uid() = id::uuid
    );

-- =====================================================
-- 5. CREATE RLS POLICIES FOR SCANS TABLE
-- =====================================================

-- Policy for users to view their own scans (handles both UUID and text)
CREATE POLICY "Users can view own scans" ON scans
    FOR SELECT USING (
        auth.uid()::text = user_id::text OR 
        auth.uid() = user_id
    );

-- Policy for users to insert their own scans (handles both UUID and text)
CREATE POLICY "Users can insert own scans" ON scans
    FOR INSERT WITH CHECK (
        auth.uid()::text = user_id::text OR 
        auth.uid() = user_id
    );

-- Policy for users to delete their own scans (handles both UUID and text)
CREATE POLICY "Users can delete own scans" ON scans
    FOR DELETE USING (
        auth.uid()::text = user_id::text OR 
        auth.uid() = user_id
    );

-- =====================================================
-- 6. GRANT NECESSARY PERMISSIONS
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
-- 7. VERIFY POLICIES ARE CREATED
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
-- 8. ALTERNATIVE SIMPLIFIED POLICIES (if above doesn't work)
-- =====================================================

-- If the above policies don't work, try these simplified ones:

-- For users table (simplified)
-- DROP POLICY IF EXISTS "Users can view own data" ON users;
-- CREATE POLICY "Users can view own data" ON users
--     FOR SELECT USING (auth.uid()::text = id);

-- For onboarding_answers table (simplified)
-- DROP POLICY IF EXISTS "Users can view own onboarding data" ON onboarding_answers;
-- CREATE POLICY "Users can view own onboarding data" ON onboarding_answers
--     FOR SELECT USING (auth.uid()::text = id);

-- For scans table (simplified)
-- DROP POLICY IF EXISTS "Users can view own scans" ON scans;
-- CREATE POLICY "Users can view own scans" ON scans
--     FOR SELECT USING (auth.uid()::text = user_id::text);

-- =====================================================
-- NOTES:
-- =====================================================
-- 1. This script handles both UUID and text ID formats
-- 2. The policies use OR conditions to handle both cases
-- 3. If the complex policies don't work, uncomment the simplified ones
-- 4. Run this script in your Supabase SQL editor
-- 5. After running, test your app to ensure data access works correctly
-- 6. Check the verification queries to ensure policies are created correctly 