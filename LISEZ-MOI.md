# Dabali Xpress : installation et mise à jour

## Fichiers
- `config.js` : vos clés Supabase (à remplir une seule fois)
- `index.html` : l'application (se remplace à chaque mise à jour)
- `supabase/schema.sql` : installation complète de la base (première installation)
- `supabase/mise-a-jour.sql` : mise à jour de la base (si vous avez déjà installé la version précédente)

## Mise à jour depuis la version précédente
1. Supabase > SQL Editor > New query : collez `supabase/mise-a-jour.sql` > Run.
2. Nommez votre administrateur : `select make_admin('07 00 00 00 00');` (votre numéro, écrit normalement) > Run.
3. Ouvrez `config.js`, remplacez les deux valeurs par votre URL et votre clé anon Supabase, enregistrez.
4. GitHub > votre dépôt > Add file > Upload files : glissez `config.js` et `index.html` (ils remplacent les anciens) > Commit changes.
5. Netlify redéploie tout seul. Dans l'application : menu > Mon compte > Actualiser mon compte.

## Première installation
1. Supabase : exécutez `supabase/schema.sql`. Authentication > Sign In / Providers > Email : désactivez « Confirm email ».
2. Remplissez `config.js`. Envoyez tout le dossier sur GitHub, puis Netlify > Import an existing project.
3. Netlify > Environment variables : `SUPABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY` (clé service_role), puis redéployez.
4. Inscrivez-vous dans l'application, puis `select make_admin('votre numéro');`.

## Sécurité
La réinitialisation du mot de passe se fait sans SMS : quiconque connaît un numéro client peut changer son mot de passe. Les comptes administrateurs sont refusés. Ajoutez une vérification par SMS avant un lancement public.
