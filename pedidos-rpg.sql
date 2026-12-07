-- RPG: tabla para registrar pedidos realizados desde el catálogo.
-- Ejecuta este archivo completo en Supabase > SQL Editor > New query.

create table if not exists public.rpg_orders (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  customer_name text not null,
  customer_last_name text not null,
  customer_phone text not null,
  delivery_address text not null default '',
  delivery_method text,
  payment_method text not null check (payment_method in ('Efectivo','Transferencia')),
  product_name text not null,
  product_price numeric(12,2) not null check (product_price >= 0),
  product_image_url text,
  status text not null default 'Nuevo'
);


-- Mantener compatibles las instalaciones anteriores y habilitar los nuevos estados.
alter table public.rpg_orders
  add column if not exists delivery_method text;

alter table public.rpg_orders
  alter column delivery_address set default '';

alter table public.rpg_orders
  drop constraint if exists rpg_orders_status_check;

-- Convertir el estado anterior "Enviado" al nuevo nombre "En camino".
update public.rpg_orders set status = 'En camino' where status = 'Enviado';

alter table public.rpg_orders
  add constraint rpg_orders_status_check
  check (status in (
    'Nuevo',
    'Confirmado',
    'En preparación',
    'Listo para recoger',
    'En camino',
    'Entregado',
    'Cancelado'
  ));

alter table public.rpg_orders
  drop constraint if exists rpg_orders_delivery_method_check;

alter table public.rpg_orders
  add constraint rpg_orders_delivery_method_check
  check (delivery_method is null or delivery_method in ('Domicilio','Recogida en tienda'));

create index if not exists rpg_orders_created_at_idx
  on public.rpg_orders (created_at desc);
create index if not exists rpg_orders_status_idx
  on public.rpg_orders (status);

alter table public.rpg_orders enable row level security;

-- Los clientes pueden registrar una compra, pero no leer pedidos.
drop policy if exists "RPG customers create orders" on public.rpg_orders;
create policy "RPG customers create orders"
  on public.rpg_orders
  for insert
  to anon, authenticated
  with check (true);

-- Solo las cuentas autorizadas como administradoras pueden consultar y gestionar pedidos.
drop policy if exists "RPG admins manage orders" on public.rpg_orders;
create policy "RPG admins manage orders"
  on public.rpg_orders
  for all
  to authenticated
  using (public.is_rpg_admin())
  with check (public.is_rpg_admin());

grant insert on public.rpg_orders to anon, authenticated;
grant select, update, delete on public.rpg_orders to authenticated;
