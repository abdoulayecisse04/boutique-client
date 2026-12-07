# Les Pages d'Erdre : boutique WordPress / WooCommerce

Projet B3.2 CMS, E-commerce & Mobile (IRIS, Mastère 1 Info Dev).
Client : librairie indépendante à Nantes (fictive). Tous les noms, adresses et e-mails sont fictifs.

**Groupe** : Rosalie-prisca ELABA-DOUA, Totchegbe AWEKE , Adoulaye Cissé

---

## 1. Contenu du dépôt

```
boutique-client/
├─ README.md            ce fichier
├─ NOTE.md              note de cadrage (partie 1)
├─ charte/              charte du client, logo, sources des images
├─ captures/            captures d'écran citées plus bas
├─ theme/               thème exporté (Twenty Twenty-Five modifié)
├─ api/                 collection Postman
├─ scripts/             sauvegarde.sh et restauration.sh
├─ sauvegardes/         sauvegarde de démonstration (base + médias)
├─ docker-compose.yml   MariaDB + WordPress + WP-CLI
├─ .env.example         noms des variables (sans les valeurs)
└─ .gitignore
```

## 2. Relancer la boutique (restauration avec Docker)

**Prérequis** : Git, Docker Desktop, et sous Windows un terminal Git Bash (ou WSL).

1. Cloner le dépôt :
   ```bash
   git clone https://github.com/abdoulayecisse04/boutique-client.git
   cd boutique-client
   ```
2. Créer le fichier `.env` à partir de l'exemple, puis y mettre des mots de passe au choix :
   ```bash
   cp .env.example .env
   ```
   Variables : `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_ROOT_PASSWORD`.
3. Lancer la restauration avec la date de la sauvegarde présente dans `sauvegardes/` :
   ```bash
   bash scripts/restauration.sh 2026-12-07
   ```
4. Ouvrir http://localhost:8080 : la boutique s'affiche avec ses produits, ses images et son thème.
5. Administration : http://localhost:8080/wp-admin.

Les commandes lancées par le script : `docker compose up -d`, `wp db import`, extraction des médias, `wp search-replace 'http://pagesderdre.local' 'http://localhost:8080' --all-tables`, `wp plugin install woocommerce --activate`, `wp theme activate`, `wp rewrite flush`.

Le changement d'adresse se fait avec `wp search-replace`, jamais avec un chercher-remplacer dans le fichier SQL : WordPress stocke des données sérialisées qui cassent si on modifie leur longueur à la main.

**Restauration testée par** : Abdoulaye sur sa propre machine, le 04/12. Résultat : [OK].
La boutique s'affiche sur http://localhost:8080 avec le thème, les produits et les images.

## 3. Captures d'écran

| N° | Capture | Fichier |
|---|---|---|
| 1 | Accueil | `captures/01-accueil.png` |
| 2 | Fiche produit | `captures/02-fiche-produit.png` |
| 3 | Panier avec code promo | `captures/03-panier.png` |
| 4 | Commande confirmée | `captures/04-commande.png` |
| 5 | Vue téléphone (390 px) | `captures/05-mobile.png` |
| 6 | Boutique restaurée dans Docker (localhost:8080) | `captures/06-docker.png` |
| bonus | E-mail de confirmation dans Mailpit | `captures/07-email.png` |

![Accueil](captures/01-accueil.jpeg)
![Fiche produit](captures/02-produit.jpeg)
![Panier](captures/03-panier.jpeg)
![Commande](captures/04-paiement.jpeg)
![Vue téléphone](captures/05-mobile.png)
![Boutique restaurée dans Docker](captures/06-docker.png)
![Configuration-email](captures/07-email.png)

## 4. Identité et design

- Charte : voir `charte/CHARTE.md`. Couleurs : bleu nuit `#1F2A44`, crème `#F6F1E7`, terracotta `#C8643C`. Polices : Playfair Display (titres) et Lora (texte).
- Palette et polices réglées une seule fois dans **Styles**, donc appliquées partout (accueil, fiche, panier, e-mail).
- Modèles retouchés, avec justification :
  - **Fiche produit** : ajout d'une ligne « Livraison offerte dès 50 € · Retour sous 14 jours · Paiement sécurisé » sous le bouton d'achat, pour lever les freins au moment de la décision.
  - **Page Boutique** : passage de 3 à 4 colonnes pour afficher plus de livres à l'écran et rester cohérent avec l'accueil.

## 5. Sources des images

Les couvertures et visuels de produits sont des images originales créées par le groupe (couvertures fictives aux couleurs de la charte). Détail et textes alternatifs : `charte/sources-images.md`.
Image principale de « Les Marées de Loire » : URL Unsplash et images proprement générées.

## 6. API (collection Postman)

Fichier : `api/boutique.postman_collection.json`, variable `baseUrl` = `http://localhost:8080` (ou `http://pagesderdre.local`).

| Requête | En-têtes envoyés et reçus |
|---|---|
| `GET /wp-json/wc/store/v1/products` | [Envoi : aucun en-tête particulier. Réception : `Content-Type: application/json`, statut 200, prix en centimes via `currency_minor_unit`.] |
| `GET /wp-json/wc/store/v1/cart` | [Envoi : aucun. Réception : en-têtes `Cart-Token` et `Nonce`, mémorisés dans des variables.] |
| `POST /wp-json/wc/store/v1/cart/add-item` | [Envoi : `Cart-Token: {{cartToken}}` et corps JSON. Réception : statut 201.] |
| `POST /wp-json/wc/store/v1/cart/update-customer` | [Envoi : `Cart-Token` (et `Nonce`) et adresses en JSON. Réception : modes de livraison calculés pour la France.] |
| `POST /wp-json/wc/store/v1/checkout` | [Envoi : `Cart-Token` et adresses en JSON. Réception : la commande apparaît dans WooCommerce.] |
| `GET /wp-json/wc/v3/orders` (sans clé) | [Réception : statut 401. C'est une bonne nouvelle : les commandes sont des données privées, seules les requêtes authentifiées y accèdent.] |

## 7. Sécurité : cinq mesures

| Mesure | Risque couvert | Statut |
|---|---|---|
| Compte administrateur qui ne s'appelle pas « admin » (`libraire_erdre`) | Force brute sur un identifiant connu | Mise en place |
| Authentification à deux facteurs (extension 2FA) | Vol ou devinette de mot de passe | Prévue en production |
| Limitation des tentatives de connexion | Essais de mots de passe en masse | Prévue en production |
| HTTPS obligatoire (certificat Let's Encrypt) | Interception des mots de passe et des commandes | Prévue en production |
| Mises à jour automatiques de WordPress et des extensions | Exploitation de failles connues | Prévue en production |

Autres points : aucun secret dans Git (`.env` ignoré, vérifié avec `git grep -nE "ck_|cs_|password|DB_PASSWORD"`), paiement Stripe en mode test uniquement, rôles au plus juste.

## 8. Sauvegarde

- `scripts/sauvegarde.sh` exporte la base (`wp db export`) et archive les médias (`tar`).
- **Chaque nuit sur un serveur** : tâche cron, par exemple `0 2 * * * /chemin/scripts/sauvegarde.sh`.
- **Où vont les fichiers** : jamais sur le même disque que le site. Par exemple un stockage distant (objet, serveur de sauvegarde) ou un second disque, avec conservation des 7 dernières sauvegardes.
- **Une sauvegarde jamais restaurée n'est pas une sauvegarde** : voir la restauration testée au point 2.

**Remarque** : le site de développement tourne sous MySQL 8.4 (Local), alors que le Docker utilise MariaDB 11. L'import s'est fait sans erreur.

### Extension de sauvegarde (bonus)

[UpdraftPlus installé sur le site Local, une sauvegarde lancée pour chaque weekend et l'adresse de save est contact@pagesderdre.example.]
- **Plus que le script** : planification, envoi vers un stockage distant, restauration en un clic.
- **Moins que le script** : elle dépend d'un WordPress qui démarre encore, alors que le script et Docker reconstruisent le site depuis zéro.

## 9. Variante : même boutique chez un hébergeur mutualisé (cPanel)

Sur un hébergement mutualisé, on fera ainsi :
1. Envoyer les fichiers de WordPress (surtout le dossier `wp-content`) par SFTP ou avec le gestionnaire de fichiers de cPanel.
2. Créer une base de données et un utilisateur dans cPanel, puis importer le fichier `.sql` avec phpMyAdmin.
3. Modifier `wp-config.php` avec le nom de la base, l'utilisateur, le mot de passe et l'hôte.
4. Changer l'adresse du site (`siteurl` et `home`), avec un outil qui gère les données sérialisées, et non avec un chercher-remplacer dans le fichier SQL.
**Quand choisir quoi** : cPanel convient à un petit site simple, géré par un commerçant sans compétences techniques. Docker convient quand on veut un environnement reproductible, testable et versionné, comme pour ce projet.
5. Activer le certificat HTTPS (Let's Encrypt) dans cPanel.
