-- RPG: ampliar pedidos para admitir carritos con varios productos.
-- Ejecutar una sola vez en Supabase > SQL Editor > New query.
alter table public.rpg_orders
  add column if not exists cart_items jsonb not null default '[]'::jsonb,
  add column if not exists cart_total_cup numeric(12,2),
  add column if not exists payment_currency text,
  add column if not exists exchange_rate numeric(12,4),
  add column if not exists amount_usd numeric(12,2);

-- Compatibilidad con pedidos anteriores: el importe existente se conserva.
update public.rpg_orders
set cart_total_cup = product_price
where cart_total_cup is null;

create index if not exists rpg_orders_cart_items_gin
  on public.rpg_orders using gin (cart_items);
