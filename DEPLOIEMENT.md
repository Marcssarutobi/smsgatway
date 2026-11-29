# Déploiement : Render (Docker) + Neon (PostgreSQL)

## 1. Neon
1. Créer un projet dans la région AWS Europe (Francfort).
2. Bouton "Connect" : désactiver "Connection pooling" et copier l'URL
   (le nom d'hôte ne contient pas "-pooler"). Elle ressemble à :
   `postgresql://USER:MOT_DE_PASSE@ep-xxxx.eu-central-1.aws.neon.tech/neondb?sslmode=require`

## 2. APP_KEY
En local : `php artisan key:generate --show`. Copier la valeur `base64:...`
et la conserver : la changer rend illisibles les données chiffrées (2FA).

## 3. Render
1. Commiter et pousser ces fichiers sur GitHub.
2. Render : New > Blueprint, choisir le dépôt.
3. Renseigner au minimum :
   - `APP_KEY` : la valeur de l'étape 2
   - `DB_URL` : l'URL Neon
   - `APP_URL` : `https://<nom-du-service>.onrender.com` (sans `/` final)
   - `FRONTEND_URL` : l'URL du site React
   - `SEED_PLANS` : `true`
4. Après le premier déploiement réussi, passer `SEED_PLANS` à `false`.
5. Vérifier `https://<service>.onrender.com/up` et `/api/plans`.

Les variables des services non utilisés peuvent rester vides.

## 4. Premier compte administrateur
S'inscrire sur le site avec un mot de passe fort, puis dans l'éditeur SQL de Neon :

    UPDATE users SET role = 'Admin' WHERE email = 'votre@email.com';

## 5. Brancher les clients
- Site : `VITE_API_URL=https://<service>.onrender.com/api` et
  `VITE_WEB_URL=https://<service>.onrender.com`, puis redéployer.
- Mobile : `EXPO_PUBLIC_API_URL=https://<service>.onrender.com/api`, puis
  reconstruire l'APK (vérifier aussi `eas.json`). Les téléphones déjà appairés
  avec l'ancienne URL doivent être appairés à nouveau.
- Google : `GOOGLE_REDIRECT_URI` et la console Google doivent utiliser la nouvelle URL.
- FedaPay : webhook sur `https://<service>.onrender.com/api/webhooks/fedapay`.

## 6. E-mails
Avec `MAIL_MAILER=log`, aucun e-mail n'est envoyé. Pour les activer : mettre
`MAIL_MAILER=smtp` et utiliser un fournisseur qui accepte le port 2525.

## Limites des offres gratuites
- Render endort le service après 15 min sans trafic entrant ; le réveil prend
  environ une minute. Pendant ce temps, worker et scheduler sont arrêtés.
- Le worker interroge la base en continu : tant que le service est éveillé,
  Neon ne se met pas en veille. L'offre gratuite Neon (100 CU-heures par mois,
  soit environ 400 h à 0,25 CU) ne couvre pas un mois complet en continu.
  Elle convient aux tests, pas à la production.

## Test local de l'image

    docker build -t smsgateway-api .
    docker run --rm -p 10000:10000 --env-file .env.docker smsgateway-api

`.env.docker` (non versionné) contient au moins APP_KEY, DB_URL, DB_CONNECTION=pgsql
et LOG_CHANNEL=stderr, sans guillemets autour des valeurs.
