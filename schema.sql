-- Soro Mets 2.0 MVP database schema for Supabase
create extension if not exists pgcrypto;

create table if not exists public.forest_properties (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  cadastral_code text,
  area_ha numeric(10,2),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.forest_stands (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.forest_properties(id) on delete cascade,
  stand_number text not null,
  tree_species text,
  age_years integer,
  area_ha numeric(10,2),
  volume_m3 numeric(12,2),
  site_type text,
  height_m numeric(6,2),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.forest_work (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.forest_properties(id) on delete cascade,
  stand_id uuid references public.forest_stands(id) on delete set null,
  work_type text not null,
  work_date date,
  tree_species text,
  plant_count integer,
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.forest_photos (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.forest_properties(id) on delete cascade,
  stand_id uuid references public.forest_stands(id) on delete cascade,
  work_id uuid references public.forest_work(id) on delete cascade,
  storage_path text not null,
  caption text,
  created_at timestamptz not null default now()
);

-- Family sharing: a property can be shared with invited family members.
create table if not exists public.property_members (
  property_id uuid not null references public.forest_properties(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'editor' check (role in ('owner','editor','viewer')),
  created_at timestamptz not null default now(),
  primary key(property_id,user_id)
);

create or replace function public.is_property_member(pid uuid)
returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.property_members m where m.property_id=pid and m.user_id=auth.uid());
$$;

create or replace function public.is_property_editor(pid uuid)
returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.property_members m where m.property_id=pid and m.user_id=auth.uid() and m.role in ('owner','editor'));
$$;

create or replace function public.add_property_owner()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.property_members(property_id,user_id,role) values(new.id,new.owner_id,'owner') on conflict do nothing;
  return new;
end; $$;
drop trigger if exists trg_add_property_owner on public.forest_properties;
create trigger trg_add_property_owner after insert on public.forest_properties for each row execute function public.add_property_owner();

alter table public.forest_properties enable row level security;
alter table public.forest_stands enable row level security;
alter table public.forest_work enable row level security;
alter table public.forest_photos enable row level security;
alter table public.property_members enable row level security;

drop policy if exists "members read properties" on public.forest_properties;
create policy "members read properties" on public.forest_properties for select to authenticated using(public.is_property_member(id));
drop policy if exists "owner creates properties" on public.forest_properties;
create policy "owner creates properties" on public.forest_properties for insert to authenticated with check(owner_id=auth.uid());
drop policy if exists "owners update properties" on public.forest_properties;
create policy "owners update properties" on public.forest_properties for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());
drop policy if exists "owners delete properties" on public.forest_properties;
create policy "owners delete properties" on public.forest_properties for delete to authenticated using(owner_id=auth.uid());

-- Members can read stands/work/photos; editors and owners can change them.
drop policy if exists "members read stands" on public.forest_stands;
create policy "members read stands" on public.forest_stands for select to authenticated using(public.is_property_member(property_id));
drop policy if exists "members insert stands" on public.forest_stands;
create policy "members insert stands" on public.forest_stands for insert to authenticated with check(public.is_property_editor(property_id));
drop policy if exists "members update stands" on public.forest_stands;
create policy "members update stands" on public.forest_stands for update to authenticated using(public.is_property_editor(property_id)) with check(public.is_property_editor(property_id));
drop policy if exists "members delete stands" on public.forest_stands;
create policy "members delete stands" on public.forest_stands for delete to authenticated using(public.is_property_editor(property_id));

drop policy if exists "members read work" on public.forest_work;
create policy "members read work" on public.forest_work for select to authenticated using(public.is_property_member(property_id));
drop policy if exists "members insert work" on public.forest_work;
create policy "members insert work" on public.forest_work for insert to authenticated with check(public.is_property_editor(property_id));
drop policy if exists "members update work" on public.forest_work;
create policy "members update work" on public.forest_work for update to authenticated using(public.is_property_editor(property_id)) with check(public.is_property_editor(property_id));
drop policy if exists "members delete work" on public.forest_work;
create policy "members delete work" on public.forest_work for delete to authenticated using(public.is_property_editor(property_id));

drop policy if exists "members read photos" on public.forest_photos;
create policy "members read photos" on public.forest_photos for select to authenticated using(public.is_property_member(property_id));
drop policy if exists "members insert photos" on public.forest_photos;
create policy "members insert photos" on public.forest_photos for insert to authenticated with check(public.is_property_editor(property_id));
drop policy if exists "members delete photos" on public.forest_photos;
create policy "members delete photos" on public.forest_photos for delete to authenticated using(public.is_property_member(property_id));

-- Only an owner can manage family membership. A future invite flow should use a trusted server function.
drop policy if exists "members can see membership" on public.property_members;
create policy "members can see membership" on public.property_members for select to authenticated using(public.is_property_member(property_id));
drop policy if exists "owners manage membership" on public.property_members;
create policy "owners manage membership" on public.property_members for all to authenticated using(exists(select 1 from public.forest_properties p where p.id=property_id and p.owner_id=auth.uid())) with check(exists(select 1 from public.forest_properties p where p.id=property_id and p.owner_id=auth.uid()));

-- Storage bucket for photos (private). Run once in Supabase SQL editor.
insert into storage.buckets(id,name,public) values('soro-mets-fotod','soro-mets-fotod',false) on conflict(id) do nothing;
