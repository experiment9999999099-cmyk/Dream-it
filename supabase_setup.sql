
-- =========================================================
-- DREAM IT
-- DATABASE AND SECURITY SETUP
-- Safe to run repeatedly
-- =========================================================


-- =========================================================
-- 1. PROFILES TABLE
-- =========================================================

create table if not exists public.profiles (
    id uuid primary key
        references auth.users(id) on delete cascade,

    email text,

    role text not null default 'user',

    credits integer not null default 6,

    created_at timestamptz not null default now()
);


-- Add missing columns if the table already existed.

alter table public.profiles
    add column if not exists email text;

alter table public.profiles
    add column if not exists role text
    default 'user';

alter table public.profiles
    add column if not exists credits integer
    default 6;

alter table public.profiles
    add column if not exists created_at timestamptz
    default now();


-- Enable Row Level Security.

alter table public.profiles
    enable row level security;


-- =========================================================
-- 2. OWNER VERIFICATION FUNCTION
-- =========================================================

-- This function checks the role in the database.
-- SECURITY DEFINER avoids recursive RLS checks when
-- the function reads the profiles table.

create or replace function public.is_dream_it_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select exists (
        select 1
        from public.profiles
        where id = (select auth.uid())
          and role = 'owner'
    );
$$;


-- Restrict direct execution to authenticated users.

revoke all on function public.is_dream_it_owner()
from public, anon;

grant execute on function public.is_dream_it_owner()
to authenticated;


-- =========================================================
-- 3. PROFILE SECURITY POLICIES
-- =========================================================

drop policy if exists "Users view own profile"
on public.profiles;

create policy "Users view own profile"
on public.profiles
for select
to authenticated
using (
    id = (select auth.uid())
);


drop policy if exists "Owners view all profiles"
on public.profiles;

create policy "Owners view all profiles"
on public.profiles
for select
to authenticated
using (
    (select public.is_dream_it_owner())
);


-- IMPORTANT:
-- No browser INSERT, UPDATE or DELETE policies are created
-- for profiles.
--
-- Users cannot change their own role or credits through
-- the normal frontend.
--
-- Owners must change privileged roles through SQL Editor.


-- =========================================================
-- 4. AUTOMATIC PROFILE CREATION
-- =========================================================

create or replace function public.handle_new_dream_it_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin

    insert into public.profiles (
        id,
        email,
        role,
        credits
    )
    values (
        new.id,
        new.email,
        'user',
        6
    )
    on conflict (id) do nothing;

    return new;

end;
$$;


-- Recreate the trigger safely.

drop trigger if exists on_dream_it_user_created
on auth.users;

create trigger on_dream_it_user_created
after insert on auth.users
for each row
execute function public.handle_new_dream_it_user();


-- =========================================================
-- 5. BACKFILL EXISTING USERS
-- =========================================================

-- Existing accounts receive a profile if one is missing.
-- Existing roles and credit values are preserved.

insert into public.profiles (
    id,
    email,
    role,
    credits
)
select
    id,
    email,
    'user',
    6
from auth.users
on conflict (id) do nothing;


-- =========================================================
-- 6. ACTIVITY LOG TABLE
-- =========================================================

create table if not exists public.activity_logs (

    id bigint generated always as identity primary key,

    user_id uuid not null
        references auth.users(id) on delete cascade,

    event text not null,

    page text,

    created_at timestamptz not null default now()

);


create index if not exists
activity_logs_created_at_idx
on public.activity_logs(created_at desc);


create index if not exists
activity_logs_user_id_idx
on public.activity_logs(user_id);


alter table public.activity_logs
enable row level security;


-- =========================================================
-- 7. ACTIVITY LOG SECURITY
-- =========================================================

drop policy if exists "Users insert own activity"
on public.activity_logs;

create policy "Users insert own activity"
on public.activity_logs
for insert
to authenticated
with check (
    user_id = (select auth.uid())
);


drop policy if exists "Owners view all activity"
on public.activity_logs;

create policy "Owners view all activity"
on public.activity_logs
for select
to authenticated
using (
    (select public.is_dream_it_owner())
);


-- Users cannot read other users' activity.
-- No browser UPDATE or DELETE policies are provided.


-- =========================================================
-- 8. PRIVATE MODEL STORAGE BUCKET
-- =========================================================

insert into storage.buckets (
    id,
    name,
    public,
    file_size_limit,
    allowed_mime_types
)
values (
    '3d-models',
    '3d-models',
    false,
    52428800,
    array['model/gltf-binary']
)
on conflict (id)
do update set
    public = false,
    file_size_limit = 52428800,
    allowed_mime_types = array['model/gltf-binary'];


-- =========================================================
-- 9. STORAGE UPLOAD POLICY
-- =========================================================

drop policy if exists "Users upload own models"
on storage.objects;

create policy "Users upload own models"
on storage.objects
for insert
to authenticated
with check (
    bucket_id = '3d-models'
    and (storage.foldername(name))[1] = (select auth.uid())::text
);


-- =========================================================
-- 10. STORAGE VIEW POLICY
-- =========================================================

drop policy if exists "Users view own models"
on storage.objects;

create policy "Users view own models"
on storage.objects
for select
to authenticated
using (
    bucket_id = '3d-models'
    and (storage.foldername(name))[1] = (select auth.uid())::text
);


-- =========================================================
-- 11. STORAGE UPDATE POLICY
-- =========================================================

drop policy if exists "Users update own models"
on storage.objects;

create policy "Users update own models"
on storage.objects
for update
to authenticated
using (
    bucket_id = '3d-models'
    and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
    bucket_id = '3d-models'
    and (storage.foldername(name))[1] = (select auth.uid())::text
);


-- =========================================================
-- 12. STORAGE DELETE POLICY
-- =========================================================

drop policy if exists "Users delete own models"
on storage.objects;

create policy "Users delete own models"
on storage.objects
for delete
to authenticated
using (
    bucket_id = '3d-models'
    and (storage.foldername(name))[1] = (select auth.uid())::text
);


-- =========================================================
-- 13. OWNER ACCOUNT ASSIGNMENT
-- =========================================================

-- IMPORTANT:
-- Run this separately after replacing the email below
-- with your own registered Dream It login email.
--
-- Do not assign the owner role to ordinary users.
--
-- Example:
-- update public.profiles
-- set role = 'owner'
-- where email = 'your-email@example.com';


-- =========================================================
-- 14. VERIFICATION
-- =========================================================

select
    id,
    email,
    role,
    credits,
    created_at
from public.profiles
order by created_at desc;


-- Check that the storage bucket is private.

select
    id,
    name,
    public
from storage.buckets
where id = '3d-models';


-- Check activity table.

select
    count(*) as activity_records
from public.activity_logs;


-- =========================================================
-- END OF DREAM IT DATABASE SETUP
-- =========================================================
