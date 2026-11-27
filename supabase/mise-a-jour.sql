-- Dabali Xpress : mise à jour de la base (à exécuter UNE fois dans Supabase > SQL Editor > Run)

-- 1. Plats du menu exceptionnel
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
