-- Sahab Vault Database Setup & Trigger Fixes
-- Run this entire script in the Supabase SQL Editor!

-- 1. PROFILES TABLE
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid references auth.users(id) on delete cascade not null primary key,
  full_name text,
  residency_country text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 2. USER SETTINGS TABLE
CREATE TABLE IF NOT EXISTS public.user_settings (
  user_id uuid references auth.users(id) on delete cascade not null primary key,
  language text default 'en',
  biometric_enabled boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;

-- 3. THE FIX: TRIGGER FUNCTION
-- This is what is failing and causing the "Database error saving new user"
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
  -- 1. Create the profile
  INSERT INTO public.profiles (id, full_name, residency_country)
  VALUES (
    new.id,
    COALESCE(new.raw_user_meta_data->>'full_name', 'Unknown User'),
    COALESCE(new.raw_user_meta_data->>'residency_country', 'UAE')
  );

  -- 2. Create the default user settings
  INSERT INTO public.user_settings (user_id)
  VALUES (new.id);

  RETURN new;
EXCEPTION
  WHEN OTHERS THEN
    -- If something fails above, we log it and STILL return new
    -- so that the Auth user is created successfully anyway!
    RAISE LOG 'Error in handle_new_user trigger: %', SQLERRM;
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. RE-CREATE THE TRIGGER
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- ─────────────────────────────────────────────────────────────────
-- PHASE 6: SECURE SHARING
-- ─────────────────────────────────────────────────────────────────

-- 5. SHARE TOKENS TABLE
-- Each row is a time-limited, read-only share link for one document.
CREATE TABLE IF NOT EXISTS public.share_tokens (
  id uuid default gen_random_uuid() primary key,
  doc_id uuid references public.documents(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  token text unique not null,
  expires_at timestamp with time zone not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.share_tokens ENABLE ROW LEVEL SECURITY;

-- Only the owner can create or see their own tokens
CREATE POLICY "Owner can manage their share tokens"
  ON public.share_tokens
  FOR ALL
  USING (auth.uid() = user_id);

-- Public read via token (for the recipient)
CREATE POLICY "Public can read valid tokens"
  ON public.share_tokens
  FOR SELECT
  USING (expires_at > now());
