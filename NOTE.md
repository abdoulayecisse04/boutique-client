# Note de cadrage : Les Pages d'Erdre

Projet B3.2 CMS, E-commerce & Mobile. Client : librairie indépendante à Nantes (fictive).
Groupe : [Prénom Nom], [Prénom Nom], [Prénom Nom].

## 1. Ce qu'un CMS fait à notre place

Au projet précédent, nous avions construit à la main un modèle de données dans Strapi, une API et une application Flutter. Ici, WordPress et WooCommerce fournissent :

- **WordPress** : l'administration, les comptes et les rôles, la bibliothèque de médias, les pages, les menus, le thème en blocs et son éditeur de site, les liens permanents.
- **WooCommerce** : les produits et leurs variations (notre « Petit Hérisson » en trois formats), les catégories et attributs, le stock, la TVA par classe de taxe (5,5 % livres, 20 % papeterie), les zones et modes de livraison, les codes promo, le panier, le tunnel de commande, les statuts de commande, les e-mails, et une API (Store API) déjà prête.
- **Résultat** : zéro ligne de code écrite pour le panier, la TVA ou les e-mails. Nos décisions ont porté sur la structure du catalogue, les règles de livraison, la charte et la sauvegarde.

**Deux limites que nous avons rencontrées**

1. **Dépendance à un écosystème** : WooCommerce, l'extension de paiement et les mises à jour de sécurité sont des morceaux que nous ne maîtrisons pas. Une faille ou une incompatibilité dans une extension touche toute la boutique, et le site doit être mis à jour en continu.
2. **Un modèle générique qui ignore le métier** : WooCommerce ne connaît pas le prix unique du livre. À notre connaissance, la loi limite les remises sur les livres neufs à 5 % : c'est à nous d'y penser, donc notre code promo `BIENVENUE10` est réservé à la papeterie. Techniquement, tout est aussi rangé dans des tables génériques (`wp_posts`, `wp_postmeta`), ce qui est pratique mais moins adapté à de très gros volumes.

## 2. Le modèle de données d'un commerce

```mermaid
erDiagram
  CATEGORIE ||--o{ PRODUIT : classe
  PRODUIT ||--o{ VARIATION : "décliné en"
  PRODUIT }o--o{ ATTRIBUT : possède
  PRODUIT }o--|| CLASSE_TAXE : "taxé selon"
  CLASSE_TAXE ||--o{ TAXE : "définit les taux"
  CLIENT ||--o{ COMMANDE : passe
  CLIENT ||--o| PANIER : possède
  PANIER ||--o{ LIGNE_PANIER : contient
  LIGNE_PANIER }o--|| PRODUIT : concerne
  COMMANDE ||--|{ LIGNE_COMMANDE : contient
  LIGNE_COMMANDE }o--|| PRODUIT : concerne
  COMMANDE }o--o| CODE_PROMO : applique
  COMMANDE }o--|| MODE_LIVRAISON : "livrée par"
  COMMANDE ||--o| PAIEMENT : "réglée par"
```

| Objet | Où il est stocké dans WordPress |
|---|---|
| Produit, variation | `wp_posts` (types `product` et `product_variation`), données dans `wp_postmeta` et `wp_wc_product_meta_lookup` |
| Catégorie | `wp_terms`, `wp_term_taxonomy`, `wp_term_relationships` |
| Attribut | attributs globaux dans `wp_woocommerce_attribute_taxonomies` ; attributs propres à un produit dans `wp_postmeta` (`_product_attributes`) |
| Client | `wp_users` et `wp_usermeta` (plus `wp_wc_customer_lookup`) |
| Panier | session dans `wp_woocommerce_sessions` ; avec la Store API, identifiée par le jeton `Cart-Token` |
| Commande et ligne de commande | tables dédiées (HPOS) `wp_wc_orders`, `wp_wc_order_addresses`, et `wp_woocommerce_order_items` / `order_itemmeta` pour les lignes |
| Taxe | `wp_woocommerce_tax_rates`, classes de taxe dans `wp_options` |
| Mode de livraison | `wp_woocommerce_shipping_zones`, `wp_woocommerce_shipping_zone_methods` |
| Paiement | moyen choisi et identifiant de transaction dans la commande ; réglages des passerelles dans `wp_options` |
| Code promo | `wp_posts` (type `shop_coupon`), règles dans `wp_postmeta` |

*(À vérifier avant le rendu avec `wp db tables` dans le shell de Local ou phpMyAdmin.)*

## 3. Le cycle de vie d'une commande

| Statut | Qui le déclenche | Stock |
|---|---|---|
| **En attente de paiement** (pending) | Le client valide le tunnel de commande | Réservé pendant le délai de conservation du stock |
| **En attente** (on-hold) | Paiement par virement : WooCommerce attend la réception des fonds | Diminué |
| **En cours** (processing) | Le prestataire de paiement confirme la carte, ou le marchand constate le virement | Diminué |
| **Terminée** (completed) | Le marchand a expédié la commande | Inchangé |
| **Annulée** (cancelled) | Le client ou le marchand, ou WooCommerce automatiquement si le paiement n'arrive pas dans le délai | Rétabli |
| **Remboursée** (refunded) | Le marchand rembourse (via le prestataire) | Rétabli si le marchand le demande |
| **Échouée** (failed) | Le prestataire de paiement refuse | Rétabli |

Exemple observé : dans Mailpit, l'e-mail « La commande n°108 a été annulée » correspond au passage au statut Annulée. [Préciser si l'annulation était manuelle ou automatique.]

## 4. Notre arbitrage : WooCommerce plutôt que du sur-mesure

1. **Délai** : tout ce que le sujet demande (12 produits, TVA à deux taux, deux livraisons, deux paiements, code promo, e-mails, API) a été configuré en [X] jours de travail. Reconstruire le panier, la TVA, les statuts et les e-mails à la main avec Strapi et Flutter nous a pris [Y] semaines au projet précédent pour un périmètre plus petit. *(Compléter avec vos vrais chiffres.)*
2. **Coût** : WooCommerce et le thème Twenty Twenty-Five sont gratuits, aucune licence à payer. Les seuls coûts réels seraient l'hébergement et la commission du prestataire de paiement (à vérifier sur son site de tarifs, nous étions en mode test).
3. **Maintenance** : la TVA, le RGPD et la sécurité évoluent, et WooCommerce publie les mises à jour correspondantes (version utilisée : 11.3.1, visible en bas des pages de l'administration). En sur-mesure, tout changement de taux ou de règle serait du code à écrire et à tester par nous.
4. **Contrepartie assumée** : dépendance aux extensions et aux versions (PHP 8.2, MySQL 8.4, WordPress 7.1). Nous la limitons à deux extensions (WooCommerce et Stripe), nous versionnons le thème, et nous prouvons la reconstruction avec une sauvegarde restaurée dans Docker.

**Quand le sur-mesure serait meilleur** : une règle métier très particulière, un très gros volume, ou une application mobile en priorité. Dans ce cas, la Store API de WooCommerce permettrait même de garder le CMS en arrière-plan et de brancher notre application Flutter dessus.
