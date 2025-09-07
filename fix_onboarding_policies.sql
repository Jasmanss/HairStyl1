-- Fix Missing Onboarding_Answers RLS Policies
-- This script adds only the missing policies for onboarding_answers table

-- =====================================================
-- 1. ENABLE RLS ON ONBOARDING_ANSWERS TABLE
-- =====================================================

-- Enable RLS on onboarding_answers table (if not already enabled)
ALTER TABLE onboarding_answers ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- 2. DROP EXISTING POLICIES (if any)
-- =====================================================

-- Drop existing policies on onboarding_answers table
DROP POLICY IF EXISTS "Users can view own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can update own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can insert own onboarding data" ON onboarding_answers;
DROP POLICY IF EXISTS "Users can delete own onboarding data" ON onboarding_answers;

-- =====================================================
-- 3. CREATE RLS POLICIES FOR ONBOARDING_ANSWERS TABLE
-- =====================================================

-- Policy for users to view their own onboarding data
CREATE POLICY "Enable select for users based on user_id" ON onboarding_answers
    FOR SELECT USING (auth.uid() = id);

-- Policy for users to update their own onboarding data
CREATE POLICY "Enable update for users based on user_id" ON onboarding_answers
    FOR UPDATE USING (auth.uid() = id);

-- Policy for users to insert their own onboarding data
CREATE POLICY "Enable insert for authenticated users" ON onboarding_answers
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Policy for users to delete their own onboarding data
CREATE POLICY "Enable delete for users based on user_id" ON onboarding_answers
    FOR DELETE USING (auth.uid() = id);

-- =====================================================
-- 4. VERIFY POLICIES ARE CREATED
-- =====================================================

-- Check if RLS is enabled on onboarding_answers table
SELECT 
    schemaname,
    tablename,
    rowsecurity as "RLS Enabled"
FROM pg_tables 
WHERE tablename = 'onboarding_answers';

-- Check all policies on onboarding_answers table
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
WHERE tablename = 'onboarding_answers'
ORDER BY policyname;

-- =====================================================
-- 5. GRANT NECESSARY PERMISSIONS
-- =====================================================

-- Grant permissions on onboarding_answers table
GRANT ALL ON onboarding_answers TO authenticated;

-- =====================================================
-- NOTES:
-- =====================================================
-- 1. This script only adds policies for onboarding_answers table
-- 2. The policy names match the pattern of your existing policies
-- 3. Uses auth.uid() = id to match your existing user policies
-- 4. Run this script in your Supabase SQL editor
-- 5. After running, test your app to ensure onboarding data access works 