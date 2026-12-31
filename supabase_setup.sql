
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
-- 14. REQUIRED SQL TABLE GRANTS
-- These grants allow authenticated users to reach the tables.
-- Row Level Security above still controls which rows they can see.
-- They reproduce grants that may previously have been added manually.
-- =========================================================

grant usage on schema public to authenticated;
grant select on table public.profiles to authenticated;
grant select, insert on table public.activity_logs to authenticated;


-- =========================================================
-- 15. VERIFICATION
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


-- Normalize legacy profile balances before enforcing the credit system.
-- Existing non-null balances are preserved; only NULL balances receive the default.
update public.profiles set credits = 6 where credits is null;
alter table public.profiles alter column credits set default 6;
alter table public.profiles alter column credits set not null;

-- =========================================================
-- 16. REAL CREDIT, DAILY QUOTA AND GENERATION FOUNDATION
-- Safe additive migration. Does not reset existing users or balances.
-- Defaults: 6 starting credits, 2 successful/pending attempts per UTC day,
-- and 1 credit per generation. Failed jobs are refunded.
-- =========================================================

create table if not exists public.credit_transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  amount integer not null,
  transaction_type text not null check (transaction_type in ('signup_grant','owner_adjustment','generation_charge','generation_refund')),
  description text,
  generation_id uuid,
  created_at timestamptz not null default now()
);

create index if not exists credit_transactions_user_created_idx
  on public.credit_transactions(user_id, created_at desc);

alter table public.credit_transactions enable row level security;
drop policy if exists "Users view own credit transactions" on public.credit_transactions;
create policy "Users view own credit transactions" on public.credit_transactions
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "Owners view all credit transactions" on public.credit_transactions;
create policy "Owners view all credit transactions" on public.credit_transactions
  for select to authenticated using ((select public.is_dream_it_owner()));

grant select on public.credit_transactions to authenticated;

create table if not exists public.generation_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  mode text not null check (mode in ('text','image')),
  prompt text,
  status text not null default 'pending' check (status in ('pending','succeeded','failed')),
  output_path text,
  credits_charged integer not null default 0,
  error_message text,
  created_at timestamptz not null default now(),
  completed_at timestamptz
);
create index if not exists generation_jobs_user_created_idx
  on public.generation_jobs(user_id, created_at desc);
alter table public.generation_jobs enable row level security;
drop policy if exists "Users view own generation jobs" on public.generation_jobs;
create policy "Users view own generation jobs" on public.generation_jobs
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "Owners view all generation jobs" on public.generation_jobs;
create policy "Owners view all generation jobs" on public.generation_jobs
  for select to authenticated using ((select public.is_dream_it_owner()));
grant select on public.generation_jobs to authenticated;

-- Owner-only credit adjustment. The browser cannot directly update profiles.credits.
create or replace function public.admin_adjust_dream_it_credits(
  p_user_id uuid, p_delta integer, p_note text default 'Owner adjustment'
) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_balance integer; v_actual integer;
begin
  if not coalesce((select public.is_dream_it_owner()), false) then
    raise exception 'Owner permission required';
  end if;
  if p_delta is null or p_delta = 0 or abs(p_delta) > 1000 then
    raise exception 'Adjustment must be between -1000 and 1000, and cannot be zero';
  end if;
  select credits into v_balance from public.profiles where id = p_user_id for update;
  if not found then raise exception 'User profile not found'; end if;
  if v_balance + p_delta < 0 then raise exception 'Credits cannot become negative'; end if;
  update public.profiles set credits = credits + p_delta where id = p_user_id returning credits into v_balance;
  insert into public.credit_transactions(user_id, amount, transaction_type, description)
    values (p_user_id, p_delta, 'owner_adjustment', left(coalesce(p_note,'Owner adjustment'),200));
  return v_balance;
end; $$;
revoke all on function public.admin_adjust_dream_it_credits(uuid,integer,text) from public, anon;
grant execute on function public.admin_adjust_dream_it_credits(uuid,integer,text) to authenticated;

-- These two functions are callable only by the Supabase service role (Edge Function).
-- Reserve is atomic: it checks credits and the daily cap, deducts one credit,
-- and creates a pending job. A failed job is refunded by finish.
create or replace function public.reserve_dream_it_generation(
  p_user_id uuid, p_mode text, p_prompt text, p_daily_limit integer default 2
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_balance integer; v_used integer; v_job uuid; v_cost integer := 1;
begin
  if current_setting('request.jwt.claim.role', true) <> 'service_role' then
    raise exception 'Service role required';
  end if;
  if p_mode not in ('text','image') then raise exception 'Invalid generation mode'; end if;
  if p_daily_limit < 1 or p_daily_limit > 20 then raise exception 'Invalid daily limit'; end if;
  perform pg_advisory_xact_lock(hashtext(p_user_id::text));
  select credits into v_balance from public.profiles where id = p_user_id for update;
  if not found then raise exception 'User profile not found'; end if;
  select count(*) into v_used from public.generation_jobs
   where user_id = p_user_id and status in ('pending','succeeded')
     and created_at >= date_trunc('day', now() at time zone 'UTC') at time zone 'UTC';
  if v_used >= p_daily_limit then raise exception 'Daily generation limit reached'; end if;
  if v_balance < v_cost then raise exception 'Not enough credits'; end if;
  update public.profiles set credits = credits - v_cost where id = p_user_id returning credits into v_balance;
  insert into public.generation_jobs(user_id,mode,prompt,status,credits_charged)
    values (p_user_id,p_mode,left(coalesce(p_prompt,''),1500),'pending',v_cost) returning id into v_job;
  insert into public.credit_transactions(user_id,amount,transaction_type,description,generation_id)
    values (p_user_id,-v_cost,'generation_charge','Generation started',v_job);
  return jsonb_build_object('job_id',v_job,'credits',v_balance,'daily_used',v_used+1,'daily_limit',p_daily_limit);
end; $$;

create or replace function public.finish_dream_it_generation(
  p_job_id uuid, p_status text, p_output_path text default null, p_error text default null
) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_job public.generation_jobs%rowtype; v_balance integer;
begin
  if current_setting('request.jwt.claim.role', true) <> 'service_role' then
    raise exception 'Service role required';
  end if;
  if p_status not in ('succeeded','failed') then raise exception 'Invalid final status'; end if;
  select * into v_job from public.generation_jobs where id=p_job_id for update;
  if not found then raise exception 'Generation job not found'; end if;
  if v_job.status <> 'pending' then
    select credits into v_balance from public.profiles where id=v_job.user_id;
    return v_balance;
  end if;
  if p_status='succeeded' and (p_output_path is null or length(p_output_path)=0) then
    raise exception 'Successful generation requires an output path';
  end if;
  update public.generation_jobs set status=p_status, output_path=case when p_status='succeeded' then p_output_path else null end,
    error_message=case when p_status='failed' then left(coalesce(p_error,'Generation failed'),500) else null end,
    completed_at=now() where id=p_job_id;
  if p_status='failed' and v_job.credits_charged > 0 then
    update public.profiles set credits=credits+v_job.credits_charged where id=v_job.user_id returning credits into v_balance;
    insert into public.credit_transactions(user_id,amount,transaction_type,description,generation_id)
      values(v_job.user_id,v_job.credits_charged,'generation_refund','Refund for failed generation',p_job_id);
  else
    select credits into v_balance from public.profiles where id=v_job.user_id;
  end if;
  return v_balance;
end; $$;
revoke all on function public.reserve_dream_it_generation(uuid,text,text,integer) from public, anon, authenticated;
revoke all on function public.finish_dream_it_generation(uuid,text,text,text) from public, anon, authenticated;
grant execute on function public.reserve_dream_it_generation(uuid,text,text,integer) to service_role;
grant execute on function public.finish_dream_it_generation(uuid,text,text,text) to service_role;

-- Record the initial six-credit grant for profiles created after this migration.
create or replace function public.handle_new_dream_it_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id,email,role,credits) values(new.id,new.email,'user',6)
    on conflict(id) do nothing;
  insert into public.credit_transactions(user_id,amount,transaction_type,description)
    values(new.id,6,'signup_grant','Welcome credits')
    on conflict do nothing;
  return new;
end; $$;

-- Existing accounts retain their current balance. The ledger is not fabricated for old accounts.

