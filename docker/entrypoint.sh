#!/bin/sh
set -e
cd /var/www/html

for name in APP_KEY DB_URL; do
    eval "value=\${$name:-}"
    if [ -z "$value" ]; then
        echo "ERREUR : la variable $name est obligatoire." >&2
        exit 1
    fi
done

export PORT="${PORT:-10000}"
export RUN_WORKER="${RUN_WORKER:-true}"
export RUN_SCHEDULER="${RUN_SCHEDULER:-true}"

# Render fournit le port d'écoute dans $PORT.
echo "Listen ${PORT}" > /etc/apache2/ports.conf
echo "export PORT=${PORT}" >> /etc/apache2/envvars

# Fichier secret Render (facultatif) pour Google Analytics.
if [ -f /etc/secrets/ga-credentials.json ]; then
    install -o www-data -g www-data -m 400 /etc/secrets/ga-credentials.json storage/app/private/ga-credentials.json
    export GOOGLE_ANALYTICS_CREDENTIALS_PATH=storage/app/private/ga-credentials.json
fi

php artisan config:cache
php artisan route:cache
php artisan view:cache

if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
    php artisan migrate --force
fi

# À activer pour le PREMIER déploiement seulement : le seeder réécrit les prix
# des plans. Ne jamais lancer "db:seed" seul, il crée des comptes de démo.
if [ "${SEED_PLANS:-false}" = "true" ]; then
    php artisan db:seed --class=PlanSeeder --force
fi

chown -R www-data:www-data storage bootstrap/cache

exec "$@"
