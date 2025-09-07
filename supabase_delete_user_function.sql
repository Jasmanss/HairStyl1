-- Create a server-side function to delete users from auth.users table
-- This function requires admin privileges to delete from auth.users

CREATE OR REPLACE FUNCTION delete_user_from_auth(user_id UUID)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Delete the user from auth.users table
  DELETE FROM auth.users WHERE id = user_id;
  
  -- Return success response
  RETURN json_build_object(
    'success', true,
    'message', 'User deleted from auth system',
    'user_id', user_id
  );
  
EXCEPTION
  WHEN OTHERS THEN
    -- Return error response
    RETURN json_build_object(
      'success', false,
      'error', SQLERRM,
      'user_id', user_id
    );
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION delete_user_from_auth(UUID) TO authenticated;

-- Create a policy to allow users to delete their own account
CREATE POLICY "Users can delete their own account" ON auth.users
  FOR DELETE USING (auth.uid() = id);

-- Note: You may need to enable RLS on auth.users if not already enabled
-- ALTER TABLE auth.users ENABLE ROW LEVEL SECURITY; 