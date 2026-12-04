#!/bin/bash
# Reconstruit la boutique dans Docker a partir d'une sauvegarde du depot.
# Usage : bash scripts/restauration.sh AAAA-MM-JJ     (date des fichiers presents dans sauvegardes/)
# Prerequis : Docker Desktop lance, fichier .env cree a partir de .env.example.
set -euo pipefail

# Git Bash sous Windows transformerait les chemins comme /sauvegardes : on l'en empeche.
export MSYS_NO_PATHCONV=1

DATE="${1:?Usage : bash scripts/restauration.sh AAAA-MM-JJ}"
ANCIENNE_ADRESSE="pagesderdre.local"
NOUVELLE_ADRESSE="http://localhost:8080"
WC_VERSION="11.3.1"

cd "$(dirname "$0")/.."

[ -f .env ] || { echo "Fichier .env manquant : copie .env.example en .env et remplis les valeurs."; exit 1; }
[ -f "sauvegardes/base-$DATE.sql" ] || { echo "Introuvable : sauvegardes/base-$DATE.sql"; exit 1; }
[ -f "sauvegardes/medias-$DATE.tar.gz" ] || { echo "Introuvable : sauvegardes/medias-$DATE.tar.gz"; exit 1; }

# on lit .env pour connaitre le nom du dossier du theme (en ignorant les retours a la ligne Windows)
set -a; source <(tr -d '\r' < .env); set +a
THEME_SLUG="${THEME_SLUG:-twentytwentyfive}"

wpcli() { docker compose run --rm -T cli wp "$@"; }

echo "1/8  Demarrage des conteneurs"
docker compose up -d db wordpress

echo "2/8  Attente de la base de donnees et de WordPress"
for i in $(seq 1 60); do
  if wpcli db check >/dev/null 2>&1; then break; fi
  sleep 3
  if [ "$i" = "60" ]; then echo "La base ne repond pas. Regarde : docker compose logs db wordpress"; exit 1; fi
done

echo "3/8  Preparation du fichier SQL"
# Local utilise MySQL 8, Docker utilise MariaDB. MariaDB ne connait pas la collation par defaut de MySQL 8.
# On change donc uniquement ce NOM de collation (le schema), pas les adresses ni les donnees du site.
sed 's/utf8mb4_0900_ai_ci/utf8mb4_unicode_520_ci/g' "sauvegardes/base-$DATE.sql" > sauvegardes/base-import.tmp.sql

echo "4/8  Import de la base"
wpcli db import /sauvegardes/base-import.tmp.sql
rm -f sauvegardes/base-import.tmp.sql

echo "5/8  Restauration des medias"
docker compose run --rm -T -u root cli sh -c \
  "tar -xzf /sauvegardes/medias-$DATE.tar.gz -C /var/www/html/wp-content && chown -R 33:33 /var/www/html/wp-content/uploads"

echo "6/8  Changement d'adresse (wp search-replace gere les donnees serialisees)"
wpcli search-replace "http://$ANCIENNE_ADRESSE" "$NOUVELLE_ADRESSE" --all-tables
wpcli search-replace "https://$ANCIENNE_ADRESSE" "$NOUVELLE_ADRESSE" --all-tables

echo "7/8  Extension WooCommerce et theme"
wpcli plugin install woocommerce --version="$WC_VERSION" --activate
wpcli theme activate "$THEME_SLUG"

echo "8/8  Liens permanents"
wpcli rewrite flush --hard

echo ""
echo "Boutique restauree : $NOUVELLE_ADRESSE"
