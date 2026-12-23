# Livrable L2 — Ingestion & Qualité des Données

**Auteur** : Yasmine (Membre B)  
**Projet** : Coopérative Agricole — Groupe 10  
**SGBD** : Oracle (schéma conçu par Ruben, Membre A)

---

## 1. Vue d'ensemble

Ce livrable couvre le chargement des 4 fichiers CSV fournis par la professeure dans le schéma Oracle, le traitement des anomalies, le calcul des 9 valeurs de contrôle (C1–C9) et les 10 requêtes métier.

### Architecture du livrable

```
sql/
├── 02_loading/                     Scripts de chargement
│   ├── 00_compat_11g.sql           Adaptation du schéma pour Oracle 11g XE
│   ├── 01_create_staging.sql       Création des 4 tables staging (STG_*)
│   ├── 02_audit_rejets.sql         Audit des anomalies sur les tables staging
│   ├── 03_load_target.sql          Transformation staging → 6 tables cibles
│   └── 04_verify.sql               Vérifications post-chargement
├── 03_queries/                     Requêtes SQL
│   ├── C1_C9_controle.sql          9 valeurs de contrôle imposées
│   └── 10_requetes_metier.sql      10 requêtes métier (techniques imposées)
loader/                             Fichiers SQL*Loader
│   ├── fermes.ctl                  Control file — fermes.csv
│   ├── clients.ctl                 Control file — clients.csv
│   ├── paniers.ctl                 Control file — paniers.csv
│   ├── commandes.ctl               Control file — commandes.csv
│   └── load_all.sh                 Script d'orchestration des 4 chargements
data/
└── rejected/
    └── commandes_rejetees.csv      354 commandes rejetées avec motif
docs/
└── chargement/
    └── audit_B1_B2.md              Rapport d'inspection et d'audit des CSV
```

---

## 2. Données source

4 fichiers CSV fournis dans `data/raw/` :

| Fichier | Lignes | Description |
|---------|--------|-------------|
| `fermes.csv` | 4 | Sites de la coopérative (siège + 3 sites) |
| `clients.csv` | 20 537 | Clients inscrits sur les différents sites |
| `paniers.csv` | 22 857 | Paniers (ressources) proposés par les sites |
| `commandes.csv` | 370 099 | Commandes passées par les clients |

---

## 3. Stratégie de chargement

Le chargement suit une approche **staging → transformation → cibles** en 6 étapes.

### Étape 1 — Création des tables staging

**Script** : `sql/02_loading/01_create_staging.sql`

Crée 4 tables `STG_FERMES`, `STG_CLIENTS`, `STG_PANIERS`, `STG_COMMANDES` en `VARCHAR2` pur, sans aucune contrainte. Cela permet de charger toutes les lignes, y compris les anomalies, pour les auditer ensuite.

### Étape 2 — Chargement brut via SQL*Loader

**Fichiers** : `loader/*.ctl` + `loader/load_all.sh`

Les 4 CSV sont chargés tels quels dans les tables staging via SQL*Loader.

**Point technique** : la variable `NLS_LANG=AMERICAN_AMERICA.AL32UTF8` est obligatoire pour interpréter correctement le point décimal (ex : `32.00`). Sans cela, Oracle en locale française attend une virgule et rejette les montants.

### Étape 3 — Audit des anomalies

**Script** : `sql/02_loading/02_audit_rejets.sql`

Identifie les **354 commandes non valides** selon la définition du sujet :
- **260** commandes référençant un panier inexistant
- **30** commandes avec un montant négatif
- **64** commandes dont la date est postérieure au début du panier

Ces commandes sont exportées dans `data/rejected/commandes_rejetees.csv` avec la colonne `motif_rejet`.

### Étape 4 — Transformation et chargement dans les tables cibles

**Script** : `sql/02_loading/03_load_target.sql`

L'ordre de chargement respecte les clés étrangères du schéma de Ruben :

```
1. SITE          ← STG_FERMES     (4 lignes)
       Normalisation du rôle : siège → SIEGE, site → SITE

2. PERSONNE      ← STG_CLIENTS    (20 472 personnes)
       Déduplication par LOWER(TRIM(email))
       Clients sans email → chacun reçoit sa propre PERSONNE

3. CLIENT_SOURCE ← STG_CLIENTS    (20 537 lignes, 1:1 avec le CSV)
       Lié à PERSONNE via le mapping de déduplication

4. PANIER        ← STG_PANIERS    (22 857 lignes)
       Conversion des dates texte en TIMESTAMP

5. GROUPE        ← STG_COMMANDES  (2 515 groupes distincts)
       Conversion id_groupe "G00001" → 1 (TO_NUMBER + REGEXP_REPLACE)

6. COMMANDE      ← STG_COMMANDES  (369 745 lignes valides)
       Exclut les 354 commandes rejetées
```

**Gestion des triggers** :
- `TRG_CMD_R08` (validation date) : désactivé pendant le bulk car les violations sont déjà filtrées en amont.
- `TRG_CMD_CAPACITE` (vérification capacité) : désactivé car les sur-réservations historiques doivent être chargées pour le calcul de C7. Réactivé immédiatement après l'insertion.

### Étape 5 — Vérification

**Script** : `sql/02_loading/04_verify.sql`

Comptages de contrôle sur les 6 tables cibles.

### Étape 6 — Valeurs de contrôle et requêtes métier

**Scripts** : `sql/03_queries/C1_C9_controle.sql` et `sql/03_queries/10_requetes_metier.sql`

---

## 4. Résultats des valeurs de contrôle C1–C9

| C | Mesure | Valeur |
|---|--------|--------|
| C1 | Personnes distinctes | **20 472** |
| C2 | Opérations non valides (total) | **354** |
|    | — panier inexistant | 260 |
|    | — montant négatif | 30 |
|    | — date commande > début panier | 64 |
| C3 | Opérations valides confirmées | **340 714** |
| C4 | Jour avec le plus d'opérations valides | **05/12/2026 — 4 405 opérations** |
| C5 | CA par site | Siège : 0 / Angers : 9 231 000 / Laval : 4 415 718 / Le Mans : 6 391 489 |
| C6 | Personnes multi-sites (>= 2) | **12 426** |
| C7 | Paniers en sur-réservation | **31** |
| C8 | Groupes multi-sites (>= 2 sites) | **1 770** |
| C9 | Places confirmées par catégorie | fromage : 136 050 / fruits : 131 966 / légumes : 133 755 / mixte : 132 409 / viande : 133 507 |

---

## 5. Requêtes métier — Techniques utilisées

Les 10 requêtes couvrent toutes les techniques imposées par le sujet :

| # | Technique | Description |
|---|-----------|-------------|
| Q1 | **Jointure externe** (LEFT JOIN) | Paniers sans aucune commande |
| Q2 | **HAVING** | Catégories à CA moyen par panier > 870 EUR |
| Q3 | **Jointure externe** (LEFT JOIN + NVL) | CA par site, y compris le siège à 0 |
| Q4 | **Sous-requête** (CTE + HAVING) | Clients dont toutes les commandes dépassent la moyenne du site |
| Q5 | **HAVING** | Sites à taux d'annulation > 10 % |
| Q6 | **Division relationnelle** | Personnes ayant commandé dans les 5 catégories |
| Q7 | **Sous-requête corrélée** | Meilleur client par panier (MAX places) |
| Q8 | **Fenêtrage** (RANK) | Site n.1 par mois en chiffre d'affaires |
| Q9 | **Fenêtrage** (AVG OVER ROWS) | Moyenne glissante 7 jours du CA journalier |
| Q10 | **Fenêtrage** (ROW_NUMBER) | Top 5 clients par site |

---

## 6. Anomalies et décisions

| Anomalie | Nombre | Décision |
|----------|--------|----------|
| Commandes avec panier inexistant | 260 | Rejetées (motif : PANIER_INEXISTANT) |
| Commandes avec montant négatif | 30 | Rejetées (motif : MONTANT_NEGATIF) |
| Commandes avec date > début panier | 64 | Rejetées (motif : DATE_APRES_DEBUT) |
| Clients avec email dupliqué (casse/espaces) | ~65 | Dédupliqués par LOWER(TRIM(email)) → 1 PERSONNE |
| Clients sans email | ~65 | Chacun reçoit sa propre PERSONNE (courriel_normalise = NULL) |
| Paniers en sur-réservation | 31 | Chargés (données historiques nécessaires pour C7) |

Conformément à la consigne : aucune donnée n'est supprimée. Les rejets sont documentés dans `data/rejected/commandes_rejetees.csv`.

---

## 7. Procédure de reproduction

### Pré-requis

- Oracle 11g XE (ou supérieur) installé et démarré
- SQL*Loader (`sqlldr`) dans le PATH
- Les 4 CSV dans `data/raw/`
- Le schéma de Ruben exécuté : `sql/01_schema/01_schema_oracle.sql`

### Commandes (exécuter dans l'ordre)

```bash
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8

# 1. Adaptation 11g (sauter si Oracle 12c+)
sqlplus coop/coop123@XE @sql/02_loading/00_compat_11g.sql

# 2. Tables staging
sqlplus coop/coop123@XE @sql/02_loading/01_create_staging.sql

# 3. Chargement CSV
sqlldr coop/coop123@XE control=loader/fermes.ctl    data=data/raw/fermes.csv
sqlldr coop/coop123@XE control=loader/clients.ctl   data=data/raw/clients.csv
sqlldr coop/coop123@XE control=loader/paniers.ctl   data=data/raw/paniers.csv
sqlldr coop/coop123@XE control=loader/commandes.ctl data=data/raw/commandes.csv

# 4. Audit
sqlplus coop/coop123@XE @sql/02_loading/02_audit_rejets.sql

# 5. Transformation → tables cibles
sqlplus coop/coop123@XE @sql/02_loading/03_load_target.sql

# 6. Vérification
sqlplus coop/coop123@XE @sql/02_loading/04_verify.sql

# 7. Valeurs de contrôle
sqlplus coop/coop123@XE @sql/03_queries/C1_C9_controle.sql

# 8. Requêtes métier
sqlplus coop/coop123@XE @sql/03_queries/10_requetes_metier.sql
```

---

## 8. Compatibilité avec le schéma de Ruben (Membre A)

- Les 6 tables cibles (`SITE`, `PERSONNE`, `CLIENT_SOURCE`, `PANIER`, `GROUPE`, `COMMANDE`) correspondent exactement au DDL de `sql/01_schema/01_schema_oracle.sql`.
- Les 40 contraintes nommées sont toutes respectées : les données invalides sont exclues avant l'insertion.
- Les 3 triggers (`TRG_CMD_R08`, `TRG_CMD_CAPACITE`, `TRG_PANIER_GARDE`) sont gérés : désactivation temporaire pour le bulk, réactivation immédiate après.
- Le script `00_compat_11g.sql` n'est nécessaire que pour Oracle 11g XE. Sur Oracle 12c+ ou 23ai (CI GitHub), le DDL de Ruben s'exécute directement.
