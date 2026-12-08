-- Deadline Reminders schema for Supabase
-- Run this in the Supabase SQL Editor if this table does not exist yet.

create table if not exists public.deadline_reminders (
  user_id uuid not null references auth.users(id) on delete cascade,
  competition_id text not null,
  enabled boolean not null default false,
  days_before integer not null default 3
    check (days_before in (1, 3, 7)),
  saved_at timestamptz not null default now(),
  primary key (user_id, competition_id)
);

create index if not exists deadline_reminders_user_saved_idx
  on public.deadline_reminders (user_id, saved_at desc);

alter table public.deadline_reminders enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'deadline_reminders'
      and policyname = 'Users can view own deadline reminders'
  ) then
    create policy "Users can view own deadline reminders"
      on public.deadline_reminders
      for select
      using (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'deadline_reminders'
      and policyname = 'Users can insert own deadline reminders'
  ) then
    create policy "Users can insert own deadline reminders"
      on public.deadline_reminders
      for insert
      with check (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'deadline_reminders'
      and policyname = 'Users can update own deadline reminders'
  ) then
    create policy "Users can update own deadline reminders"
      on public.deadline_reminders
      for update
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public'
      and tablename = 'deadline_reminders'
      and policyname = 'Users can delete own deadline reminders'
  ) then
    create policy "Users can delete own deadline reminders"
      on public.deadline_reminders
      for delete
      using (auth.uid() = user_id);
  end if;
end $$;
