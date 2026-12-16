create extension if not exists btree_gist with schema extensions;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  email text not null unique,
  phone text not null default '',
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'phone', '')
  )
  on conflict (id) do update
  set full_name = excluded.full_name,
      email = excluded.email,
      phone = excluded.phone;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert or update of email on auth.users
for each row execute procedure public.handle_new_user();

create table if not exists public.cars (
  id text not null,
  owner_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  brand text not null,
  model text not null,
  year integer not null check (year between 1900 and 2200),
  registration_number text not null,
  price_per_day numeric(10, 2) not null check (price_per_day >= 0),
  description text not null default '',
  fuel_type text not null,
  transmission text not null,
  seats integer not null check (seats > 0),
  color text not null,
  images text[] not null default '{}',
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (id, owner_id),
  unique (owner_id, registration_number)
);

create table if not exists public.customers (
  id text not null,
  owner_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  email text not null,
  phone text not null default '',
  created_at timestamptz not null default now(),
  primary key (id, owner_id),
  unique (owner_id, email)
);

create table if not exists public.bookings (
  id text primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  customer_name text not null,
  customer_email text not null,
  customer_phone text not null default '',
  car_id text not null,
  pickup_date date not null,
  return_date date not null,
  total_price numeric(10, 2) not null check (total_price >= 0),
  status text not null check (
    status in ('Pending', 'Confirmed', 'Cancelled', 'Completed')
  ),
  created_at timestamptz not null default now(),
  check (return_date > pickup_date),
  foreign key (car_id, owner_id)
    references public.cars (id, owner_id) on delete restrict,
  exclude using gist (
    owner_id with =,
    car_id with =,
    daterange(pickup_date, return_date, '[)') with &&
  ) where (status in ('Pending', 'Confirmed'))
);

create index if not exists bookings_owner_created_idx
  on public.bookings (owner_id, created_at desc);
create index if not exists bookings_owner_dates_idx
  on public.bookings (owner_id, pickup_date, return_date);

alter table public.profiles enable row level security;
alter table public.cars enable row level security;
alter table public.customers enable row level security;
alter table public.bookings enable row level security;

drop policy if exists "Users can read their own profile" on public.profiles;
create policy "Users can read their own profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

drop policy if exists "Owners manage their cars" on public.cars;
create policy "Owners manage their cars"
  on public.cars for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Owners manage their customers" on public.customers;
create policy "Owners manage their customers"
  on public.customers for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Owners manage their bookings" on public.bookings;
create policy "Owners manage their bookings"
  on public.bookings for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

grant usage on schema public to authenticated;
grant select, insert, update, delete
  on public.profiles, public.cars, public.customers, public.bookings
  to authenticated;

insert into storage.buckets (id, name, public)
values ('car-images', 'car-images', true)
on conflict (id) do update set public = excluded.public;

drop policy if exists "Owners upload their car photos" on storage.objects;
create policy "Owners upload their car photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'car-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners update their car photos" on storage.objects;
create policy "Owners update their car photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'car-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'car-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners delete their car photos" on storage.objects;
create policy "Owners delete their car photos"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'car-images'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
