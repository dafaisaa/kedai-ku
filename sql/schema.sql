create table public.menu (
  id uuid primary key default gen_random_uuid(),
  category text not null,
  name text not null,
  price integer not null check (price >= 0),
  available boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.menu_variants (
  id uuid primary key default gen_random_uuid(),
  menu_id uuid not null references public.menu(id) on delete cascade,
  name text not null,
  extra_price integer not null default 0
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'buyer' check (role in ('buyer', 'owner'))
);

create table public.orders (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id),
  customer_name text not null,
  pickup_time timestamptz not null,
  status text not null default 'baru'
    check (status in ('baru', 'diproses', 'siap', 'selesai', 'dibatalkan')),
  total integer not null check (total >= 0),
  created_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  menu_id uuid references public.menu(id) on delete set null,
  variant_id uuid references public.menu_variants(id) on delete set null,
  menu_name text not null,
  variant_name text,
  quantity integer not null check (quantity > 0),
  note text not null default '',
  unit_price integer not null check (unit_price >= 0)
);

create function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

insert into public.profiles (id) select id from auth.users on conflict do nothing;

create function public.is_owner()
returns boolean language sql security definer stable set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'owner');
$$;

alter table public.menu enable row level security;
alter table public.menu_variants enable row level security;
alter table public.profiles enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

create policy "menu_read" on public.menu for select to authenticated using (true);
create policy "menu_owner_write" on public.menu for all to authenticated
  using (public.is_owner()) with check (public.is_owner());

create policy "variants_read" on public.menu_variants for select to authenticated using (true);
create policy "variants_owner_write" on public.menu_variants for all to authenticated
  using (public.is_owner()) with check (public.is_owner());

create policy "profiles_read_own" on public.profiles
  for select to authenticated using (id = auth.uid());

create policy "orders_read" on public.orders for select to authenticated
  using (user_id = auth.uid() or public.is_owner());
create policy "orders_insert" on public.orders for insert to authenticated
  with check (user_id = auth.uid() and status = 'baru');
create policy "orders_owner_update" on public.orders for update to authenticated
  using (public.is_owner()) with check (public.is_owner());

create policy "items_read" on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o
    where o.id = order_items.order_id and (o.user_id = auth.uid() or public.is_owner())));
create policy "items_insert" on public.order_items for insert to authenticated
  with check (exists (select 1 from public.orders o
    where o.id = order_items.order_id and o.user_id = auth.uid()));

insert into public.menu (id, category, name, price, available) values
  ('a0000000-0000-0000-0000-000000000001', 'Kopi', 'Kopi Susu', 18000, true),
  ('a0000000-0000-0000-0000-000000000002', 'Kopi', 'Americano', 15000, true),
  ('a0000000-0000-0000-0000-000000000003', 'Non-kopi', 'Matcha Latte', 22000, false),
  ('a0000000-0000-0000-0000-000000000004', 'Makanan', 'Roti Bakar', 14000, true);

insert into public.menu_variants (menu_id, name, extra_price) values
  ('a0000000-0000-0000-0000-000000000001', 'Less sugar', 0),
  ('a0000000-0000-0000-0000-000000000001', 'Large', 4000);