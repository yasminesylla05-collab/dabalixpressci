-- Dabali Xpress : à coller dans Supabase > SQL Editor > Run

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  name text, phone text unique,
  role text not null default 'client' check (role in ('client','admin')),
  created_at timestamptz default now());

create function is_admin() returns boolean language sql security definer stable set search_path = public as
$$ select exists (select 1 from profiles where id = auth.uid() and role = 'admin') $$;

create function handle_new_user() returns trigger language plpgsql security definer set search_path = public as
$$ begin insert into profiles (id, name, phone) values (new.id, new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'phone'); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

create table dishes (
  id bigint generated always as identity primary key,
  name text not null, category text not null, price int not null,
  description text default '', img_url text, available boolean default true,
  created_at timestamptz default now());

create table settings (
  id int primary key default 1 check (id = 1),
  wave_url text default 'https://pay.wave.com/m/VOTRE_LIEN',
  promo_on boolean default true, promo_title text, promo_details text);

create table orders (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users,
  customer_name text, customer_phone text,
  items jsonb not null, total int not null, mode text not null, pos text default '',
  status smallint not null default 0,  -- 0 en cours, 1 effectuée, 2 échouée
  tx text, created_at timestamptz default now());

alter table profiles enable row level security;
alter table dishes enable row level security;
alter table settings enable row level security;
alter table orders enable row level security;

create policy "profil: soi ou admin" on profiles for select using (id = auth.uid() or is_admin());
create policy "plats: lecture" on dishes for select using (true);
create policy "plats: admin" on dishes for all using (is_admin()) with check (is_admin());
create policy "réglages: lecture" on settings for select using (true);
create policy "réglages: admin" on settings for update using (is_admin());
create policy "commandes: lecture" on orders for select using (user_id = auth.uid() or is_admin());
create policy "commandes: création" on orders for insert with check (user_id = auth.uid());
create policy "commandes: admin" on orders for update using (is_admin());

-- le client enregistre l'identifiant de transaction Wave de sa propre commande
create function set_order_tx(oid bigint, t text) returns void language sql security definer set search_path = public as
$$ update orders set tx = t where id = oid and user_id = auth.uid() and status <> 2 $$;

-- photos des plats
insert into storage.buckets (id, name, public) values ('dishes', 'dishes', true) on conflict do nothing;
create policy "photos: lecture" on storage.objects for select using (bucket_id = 'dishes');
create policy "photos: admin" on storage.objects for all using (bucket_id = 'dishes' and is_admin()) with check (bucket_id = 'dishes' and is_admin());

alter publication supabase_realtime add table orders, dishes, settings;

insert into settings (id, promo_title, promo_details) values (1, 'Menu spécial du week-end',
 E'Poulet braisé entier + alloco + jus : 6 500 F au lieu de 7 000 F.\nSamedi et dimanche, de 12h à 22h.');

insert into dishes (name, category, price, description) values
('Omelette + pain','Petit déjeuner',1000,'Omelette aux oignons, pain beurré'),
('Café / thé au lait','Petit déjeuner',500,'Boisson chaude'),
('Alloco œuf','Grillades',1500,'Banane plantain frite et œuf'),
('Garba Ivoire','Grillades',2000,'Attiéké, poisson thon frit'),
('Poulet braisé Mako (1/4)','Grillades',2500,'1/4 ; 1/2 à 4 000 F ; entier à 7 000 F'),
('Poisson braisé Dabali','Grillades',7000,'Tilapia braisé (8 000 F selon taille)'),
('Sauce feuille mix gombo','Sauces',3000,'Poulet frit, huile rouge'),
('Sauce graine VIP','Sauces',5000,'Mérou fumé, crabe poilu, viande, 2 accompagnements'),
('Choukouya de poulet','Menu du soir',4000,'À partir de 16h'),
('Lunch box Garba','Lunch box',2500,'Garba + alloco + jus + salade de fruit');



alter table settings add column if not exists promo_dishes bigint[] default '{}';

-- 2. Un profil manquant peut être recréé par l'application
drop policy if exists "profil: création" on profiles;
create policy "profil: création" on profiles for insert with check (id = auth.uid() and role = 'client');

-- 3. Recréer les profils des comptes créés avant l'installation de la base
insert into profiles (id, name, phone)
select id, raw_user_meta_data->>'name', raw_user_meta_data->>'phone' from auth.users
where id not in (select id from profiles);

-- 4. Outil pour nommer un administrateur avec son numéro tel qu'on l'écrit normalement
create or replace function make_admin(num text) returns text language plpgsql security definer set search_path = public as
$$
declare d text := right(regexp_replace(num, '\D', '', 'g'), 9); n int;
begin
  update profiles set role = 'admin' where right(phone, 9) = d;
  get diagnostics n = row_count;
  return case when n > 0 then n || ' compte(s) nommé(s) administrateur'
              else 'Aucun compte avec ce numéro : inscrivez-vous d''abord dans l''application' end;
end $$;
revoke execute on function make_admin(text) from public, anon, authenticated;

-- 5. Nommer votre administrateur (remplacez par VOTRE numéro, écrit comme d'habitude) :
-- select make_admin('07 00 00 00 00');
-- Vérifier les comptes :
-- select name, phone, role from profiles;
