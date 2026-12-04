#!/bin/bash
# Sauvegarde de la boutique : base de donnees (produits, commandes, reglages, pages) + medias (images, logo, polices)
#
# A lancer depuis le dossier de WordPress (celui qui contient wp-content),
# par exemple dans le "site shell" de Local.
# Usage : bash sauvegarde.sh [dossier-de-destination]    (par defaut : ./sauvegardes)
#
# Sur un serveur, on la lancerait chaque nuit avec une tache cron, par exemple :
#   0 2 * * * cd /var/www/html && bash /chemin/scripts/sauvegarde.sh /mnt/sauvegardes
# Les fichiers doivent aller sur un AUTRE disque que le site (stockage distant, second disque).
set -euo pipefail

DEST="${1:-./sauvegardes}"
DATE=$(date +%F)

mkdir -p "$DEST"

# la base : produits, commandes, reglages, pages
wp db export "$DEST/base-$DATE.sql"

# les medias : images des produits, logo
tar -czf "$DEST/medias-$DATE.tar.gz" -C wp-content uploads

echo "Sauvegarde du $DATE terminee dans $DEST :"
ls -lh "$DEST/base-$DATE.sql" "$DEST/medias-$DATE.tar.gz"
