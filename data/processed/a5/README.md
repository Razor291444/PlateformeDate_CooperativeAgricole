# Fichier à plat des commandes (A5)

**Grain : une ligne par commande chargée, identifiée par `id_commande`.** 369 745 lignes, 30 colonnes. Il sert à démontrer la normalisation : [Normalisation démontrée](../../../docs/modelisation/05_normalisation_demontree.md).

> **Données personnelles.** Le fichier recopie les noms, courriels et téléphones de `data/raw/clients.csv`, déjà présents dans ce dépôt. Les courriels utilisent tous le domaine d'exemple `example.org`. Avec de vraies données, il ne faudrait pas le publier.

## Fichiers

| Fichier | Lignes | Taille | Contenu |
|---|---:|---:|---|
| `a5_commandes_a_plat.csv.gz` | 369 745 | 16,4 Mo | **Fichier complet**, compressé (105,0 Mo une fois décompressé, trop pour GitHub) |
| `a5_commandes_a_plat_extrait.csv` | 25 | 7 Ko | Extrait lisible : cinq lignes par cas (premières commandes, avec groupe, client sans courriel, personne ayant deux clients, sites différents) |
| `a5_complement_site.csv` | 1 | 48 o | Le siège : aucune commande ne le porte |
| `a5_complement_personne.csv`, `_client_source`, `_panier`, `_groupe` | 0 | en-tête seul | Rien à compléter dans ce jeu |
| `SHA256SUMS` | | | Empreinte de chaque fichier, CSV décompressé compris |
| `EMPREINTE_STABLE` | | | Empreinte du CSV sans la colonne `id_personne` |

SHA-256 du CSV décompressé : `2fb81ef77dc5b88a6d509a1692e441846a70b47a5560522336806e7534ebafbb`
SHA-256 du `.gz` : `c5e52616bc0c1d61da6e6d3badbffeaa729e987b3ed2566c7c374a7dbdf6adaa`
Empreinte stable : `7e3c1d2332a13a8c8d2e570b424fa608ec61c3694bb6fcf6264d14b44fc7445d`

**Pourquoi deux empreintes ?** `id_personne` est attribué pendant le chargement, sans ordre fixe. Il change donc d'une installation à l'autre, et les deux premières empreintes aussi. L'empreinte stable ignore cette colonne : elle est identique sur les deux installations essayées.

## Source et filtres

- `data/raw/*.csv`, inchangés depuis le commit `f5f84c2`, chargés par les scripts de Yasmine (`d258f05`) dans le schéma de Ruben (`a9a8a51`).
- Seul filtre : les 354 commandes rejetées à ce chargement (montant négatif, panier absent, date après le début) n'y sont pas. Les commandes annulées et les 31 paniers sur-réservés de l'historique y sont.
- Export du 24/12/2026, Oracle AI Database 26ai Free 23.26.4.

## Format

UTF-8, en-tête, virgule, fin de ligne LF, tri par `id_commande`. Dates `AAAA-MM-JJ HH:MM:SS`, point décimal, identifiants écrits en entier. **Valeur absente = champ vide.** Un texte est entre guillemets s'il contient une virgule, un guillemet, un saut de ligne ou un espace au bord ; un guillemet interne est doublé. Dans les compléments, tous les textes sont entre guillemets.

Attention : un tableur peut retirer le zéro initial des téléphones. Importer cette colonne en texte.

## Colonnes

| N° | Colonne | Type Oracle | Vide possible | Origine | Sens |
|---:|---|---|---|---|---|
| 1 | `id_commande` | `NUMBER(19)` | non | `COMMANDE` | **Clé** du fichier |
| 2 | `commande_date` | `TIMESTAMP` | non | `COMMANDE.date_commande` | Date de la commande |
| 3 | `commande_nb_places` | `NUMBER` | non | `COMMANDE.nb_places` | Quantité |
| 4 | `commande_montant` | `NUMBER(12,2)` | non | `COMMANDE.montant` | Montant |
| 5 | `commande_statut` | `VARCHAR2(20)` | non | `COMMANDE.statut` | `CONFIRMEE` ou `ANNULEE` |
| 6 | `id_groupe` | `NUMBER(19)` | **oui** | `COMMANDE` | Groupe, facultatif |
| 7 | `id_client_source` | `NUMBER(19)` | non | `COMMANDE` | Client du fichier source |
| 8 | `client_nom` | `VARCHAR2(100)` | oui | `CLIENT_SOURCE.nom_source` | Tel que chargé, identique au CSV brut |
| 9 | `client_prenom` | `VARCHAR2(100)` | oui | `CLIENT_SOURCE.prenom_source` | Tel que chargé, identique au CSV brut |
| 10 | `client_email_source` | `VARCHAR2(320)` | **oui** | `CLIENT_SOURCE.email_source` | Valeur telle que chargée dans `CLIENT_SOURCE.email_source` : majuscules et espace final gardés, **espace initial perdu au chargement** (voir plus bas) |
| 11 | `client_telephone` | `VARCHAR2(40)` | oui | `CLIENT_SOURCE.telephone_source` | Tel que chargé, identique au CSV brut |
| 12 | `client_ville` | `VARCHAR2(100)` | oui | `CLIENT_SOURCE.ville_source` | Ville du client, pas du site |
| 13 | `client_date_inscription` | `TIMESTAMP` | oui | `CLIENT_SOURCE.date_inscription_source` | Date d'inscription |
| 14 | `id_personne` | `NUMBER(19)` | non | `CLIENT_SOURCE` | Personne dédupliquée ; numéro propre à chaque installation |
| 15 | `personne_courriel_normalise` | `VARCHAR2(320)` | **oui** | `PERSONNE.courriel_normalise` | Minuscules, sans espace au bord |
| 16 | `client_site_id` | `NUMBER(19)` | non | `CLIENT_SOURCE.id_site_origine` | **Site d'origine du client** |
| 17 | `client_site_nom` | `VARCHAR2(100)` | non | `SITE.nom` | |
| 18 | `client_site_ville` | `VARCHAR2(100)` | non | `SITE.ville` | |
| 19 | `client_site_role` | `VARCHAR2(10)` | non | `SITE.role` | `SIEGE` ou `SITE` |
| 20 | `id_panier` | `NUMBER(19)` | non | `COMMANDE` | Panier commandé |
| 21 | `panier_libelle` | `VARCHAR2(200)` | non | `PANIER.libelle` | |
| 22 | `panier_categorie` | `VARCHAR2(100)` | non | `PANIER.categorie` | |
| 23 | `panier_debut` | `TIMESTAMP` | non | `PANIER.debut` | Début prévu |
| 24 | `panier_duree_minutes` | `NUMBER` | non | `PANIER.duree_minutes` | Durée, en minutes |
| 25 | `panier_capacite` | `NUMBER` | non | `PANIER.capacite` | Places du panier |
| 26 | `panier_prix_unitaire` | `NUMBER(12,2)` | non | `PANIER.prix_unitaire` | Prix d'une place |
| 27 | `panier_site_id` | `NUMBER(19)` | non | `PANIER.id_site` | **Site du panier, donc de la commande** |
| 28 | `panier_site_nom` | `VARCHAR2(100)` | non | `SITE.nom` | |
| 29 | `panier_site_ville` | `VARCHAR2(100)` | non | `SITE.ville` | |
| 30 | `panier_site_role` | `VARCHAR2(10)` | non | `SITE.role` | `SIEGE` ou `SITE` |

« Vide possible » suit le schéma. Dans ce jeu, seules les colonnes 6, 10 et 15 ont des vides.

**Courriel source et CSV brut.** Dans `data/raw/clients.csv`, 32 courriels ont un espace avant et un espace après. Le chargement SQL\*Loader (`loader/clients.ctl`, option `OPTIONALLY ENCLOSED BY`) retire l'espace initial et garde l'espace final. L'export reproduit ensuite exactement la valeur chargée. Cette colonne diffère donc du CSV brut pour 32 clients, soit 274 lignes. Le CSV brut reste la référence. Détail : [document principal](../../../docs/modelisation/05_normalisation_demontree.md#fidélité-au-csv-brut).

Vérifier les fichiers sous Linux ou Git Bash, depuis ce dossier :

```bash
gzip -dk a5_commandes_a_plat.csv.gz && sha256sum -c SHA256SUMS
```

Les régénérer : voir la [section 10 du document](../../../docs/modelisation/05_normalisation_demontree.md#10-reproduire).
