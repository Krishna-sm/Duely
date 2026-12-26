create extension if not exists moddatetime with schema extensions;

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text,
  currency text not null default 'INR' check (currency ~ '^[A-Z]{3}$'),
  timezone text not null default 'Asia/Kolkata',
  created_at timestamptz not null default now()
);

create table public.categories (
  id smallint primary key,
  name text not null unique,
  icon text not null,
  color text not null check (color ~ '^#[0-9A-F]{6}$')
);

insert into public.categories (id, name, icon, color) values
  (1, 'Entertainment', 'movie', '#8E24AA'),
  (2, 'Utilities', 'bolt', '#F9A825'),
  (3, 'Software', 'code', '#1E88E5'),
  (4, 'Insurance', 'shield', '#00897B'),
  (5, 'Housing', 'home', '#6D4C41'),
  (6, 'Loans', 'account_balance', '#E53935'),
  (7, 'Health', 'favorite', '#D81B60'),
  (8, 'Other', 'category', '#546E7A');

create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  category_id smallint not null references public.categories (id),
  name text not null check (btrim(name) <> ''),
  amount numeric(12,2) not null check (amount > 0),
  interval_count integer not null check (interval_count > 0),
  interval_unit text not null check (interval_unit in ('day', 'week', 'month', 'year')),
  first_payment_date date not null,
  end_date date check (end_date >= first_payment_date),
  payment_method text not null check (payment_method in ('upi', 'card', 'cash', 'bank')),
  status text not null default 'active' check (status in ('active', 'paused', 'archived')),
  reminder_days integer not null check (reminder_days >= 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, user_id)
);

create index subscriptions_user_id_idx on public.subscriptions (user_id);

create trigger subscriptions_set_updated_at
  before update on public.subscriptions
  for each row execute function extensions.moddatetime (updated_at);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  subscription_id uuid not null,
  amount numeric(12,2) not null check (amount > 0),
  due_date date not null,
  status text not null default 'pending' check (status in ('pending', 'paid', 'skipped')),
  paid_at timestamptz,
  unique (subscription_id, due_date),
  constraint payments_subscription_owner_fkey
    foreign key (subscription_id, user_id)
    references public.subscriptions (id, user_id) on delete cascade,
  constraint payments_paid_at_matches_status
    check ((status = 'paid') = (paid_at is not null))
);

create index payments_user_id_due_date_idx on public.payments (user_id, due_date);

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.subscriptions enable row level security;
alter table public.payments enable row level security;

revoke all on public.profiles, public.categories, public.subscriptions, public.payments
  from anon, authenticated;

grant select on public.categories to authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.subscriptions, public.payments to authenticated;

create policy "Users read categories" on public.categories
  for select to authenticated
  using (true);

create policy "Users read their own profile" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

create policy "Users update their own profile" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy "Users manage their own subscriptions" on public.subscriptions
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users manage their own payments" on public.payments
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end;
$$;

revoke execute on function public.create_profile_for_new_user() from public, anon, authenticated;

create trigger create_profile_after_sign_up
  after insert on auth.users
  for each row execute function public.create_profile_for_new_user();
