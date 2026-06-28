-- ============================================================
--  Snorkråkan – Supabase-schema
--  Kör allt i Supabase: Dashboard → SQL Editor → New query → Run
-- ============================================================

-- 1. ANNONSER -------------------------------------------------
create table if not exists public.listings (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  user_id      uuid references auth.users(id) on delete set null,
  title        text not null,
  category     text not null,
  condition    text,
  price        integer not null default 0,
  place        text,
  lat          double precision,
  lng          double precision,
  description  text,
  image_url    text,
  seller_name  text,
  seller_phone text
);

alter table public.listings enable row level security;

-- Alla får läsa annonser (även utloggade besökare)
create policy "listings_read_all"
  on public.listings for select using (true);

-- Bara inloggade får skapa, och bara i sitt eget namn
create policy "listings_insert_own"
  on public.listings for insert
  with check (auth.uid() = user_id);

-- Bara ägaren får ändra/ta bort sin annons
create policy "listings_update_own"
  on public.listings for update using (auth.uid() = user_id);
create policy "listings_delete_own"
  on public.listings for delete using (auth.uid() = user_id);


-- 2. FAVORITER (sparade annonser, privat per användare) -------
create table if not exists public.favorites (
  user_id    uuid not null references auth.users(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

alter table public.favorites enable row level security;

create policy "favorites_select_own"
  on public.favorites for select using (auth.uid() = user_id);
create policy "favorites_insert_own"
  on public.favorites for insert with check (auth.uid() = user_id);
create policy "favorites_delete_own"
  on public.favorites for delete using (auth.uid() = user_id);


-- 3. BILDER (Storage) -----------------------------------------
-- Skapar en publik bucket för annonsbilder.
insert into storage.buckets (id, name, public)
values ('listing-images', 'listing-images', true)
on conflict (id) do nothing;

-- Alla får se bilderna
create policy "images_public_read"
  on storage.objects for select
  using (bucket_id = 'listing-images');

-- Inloggade får ladda upp bilder
create policy "images_auth_upload"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'listing-images');


-- 4. (VALFRITT) Exempelannonser ------------------------------
-- Lägg in några rader så sidan inte är tom från start.
-- user_id är null här (systemannonser). Kör om du vill.
insert into public.listings (title, category, condition, price, place, lat, lng, description, seller_name, seller_phone) values
  ('Soffa, 3-sits i grått tyg','mobler','Bra skick',1500,'Göteborg, Majorna',57.6975,11.93,'Skön och rymlig 3-sitssoffa i fint skick. Hämtas själv.','Sara L.','070-413 22 18'),
  ('Barncykel 16 tum, blå','fordon','Bra skick',450,'Malmö, Limhamn',55.587,12.93,'Fungerar fint, lite repor. Stödhjul medföljer.','Emelie','076-220 87 33'),
  ('Stor monstera i kruka','hem','Nyskick',250,'Lund, centrum',55.7047,13.191,'Ca 1 meter hög. Krukan ingår. Hämtas.','Tove','073-310 76 90'),
  ('Akustisk gitarr för nybörjare','fritid','Använt',0,'Västerås',59.6099,16.5448,'Skänkes bort! Behöver nya strängar.','Petter','070-882 33 41');
