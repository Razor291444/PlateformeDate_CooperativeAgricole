# Modélisation relationnelle et normalisation

Le dictionnaire de données détaillant les colonnes, leurs types, tailles, nullabilités, contraintes et correspondances source-cible est disponible dans [03_dictionnaire_donnees.md](./03_dictionnaire_donnees.md).

## 1. Périmètre et faits observés

Le modèle prend les quatre CSV de `data/raw/` comme source factuelle et conserve les identifiants source. Les transformations ne modifient pas les fichiers bruts.

Audit effectué sur les fichiers présents :

| Fichier | Lignes | Constat utile au modèle |
|---|---:|---|
| `fermes.csv` | 4 | Identifiant, nom, ville et rôle ; les rôles observés sont `siège` et `site`. |
| `clients.csv` | 20 537 | Identifiant source unique dans ce fichier et rattachement d'origine renseigné pour chaque ligne ; 34 courriels absents ; 65 valeurs de courriel normalisé apparaissent sur plusieurs lignes. |
| `paniers.csv` | 22 857 | Identifiants uniques ; début, durée, capacité et prix unitaire sont fournis ; capacités observées de 20 à 80, durées de 45 à 120 minutes. |
| `commandes.csv` | 370 099 | Identifiants uniques ; quantités entières observées de 1 à 3 ; statuts observés `CONFIRMEE` et `ANNULEE`. |

Anomalies relevées dans les commandes source : 30 montants négatifs, 260 références vers un panier absent et 64 dates de commande postérieures au début du panier référencé. Ces lignes ne satisfont pas les règles métier retenues : elles doivent être dirigées vers les rejets avec leur motif, plutôt que de relâcher les contraintes du modèle ou de modifier les CSV bruts. Les montants valides observés sont représentés avec deux décimales ; le montant minimal et maximal observés dans la source sont respectivement -132,00 et 135,00.

Les limites observées dans les CSV ne sont pas automatiquement des limites métier. En particulier, la valeur maximale de quantité observée (3) ne justifie pas un plafond général de 3 places. La capacité du panier constitue la limite métier dynamique.

## 2. Règles de gestion

| Règle | Formulation vérifiable | Application principale |
|---|---|---|
| R01 | Chaque site possède un identifiant unique et un rôle explicite. | PK de `SITE`, rôle obligatoire et domaine `SIEGE` / `SITE`. |
| R02 | Chaque client source conserve son identifiant et son rattachement d'origine. | PK de `CLIENT_SOURCE`, FK obligatoire vers `SITE`. |
| R03 | Deux courriels non absents ayant la même valeur normalisée désignent la même personne ; un courriel absent ne fusionne aucune ligne. | Courriel normalisé unique lorsqu'il est renseigné ; résolution de personne à l'ingestion. |
| R04 | Chaque panier est rattaché à un seul site. | FK obligatoire de `PANIER` vers `SITE`. |
| R05 | Chaque panier possède un début et une capacité documentée strictement positive. | `NOT NULL` et `CHECK` local sur la capacité. |
| R06 | Une commande métier concerne un client source et un panier existants. | Deux FK obligatoires de `COMMANDE`. |
| R07 | Le montant d'une nouvelle commande est positif ou nul. | `CHECK montant >= 0` ; les 30 montants négatifs source sont rejetés ou examinés. |
| R08 | La date d'une commande valide ne dépasse pas le début du panier. | Contrôle inter-table à l'insertion et lors d'une modification concernée. |
| R09 | La quantité est un entier positif ; son maximum dépend de la capacité disponible et non d'un plafond arbitraire déduit des CSV. | Type entier, `CHECK nb_places >= 1`, puis contrôle de capacité. |
| R10 | Le statut appartient au domaine `CONFIRMEE` ou `ANNULEE`. | `CHECK` de domaine. |
| R11 | Une commande peut appartenir à zéro ou un groupe ; un groupe peut réunir plusieurs commandes et engager plusieurs sites. | FK nullable de `COMMANDE` vers `GROUPE` ; sites dérivés des paniers des commandes du groupe. |
| R12 | Une nouvelle réservation ne dépasse pas la capacité ; une opération groupée multi-sites est entièrement acceptée ou entièrement annulée. | Contrôle interlignes transactionnel, sérialisé par panier ; validation et écriture du groupe atomiques. |

Pour R03, la normalisation retenue est `lower(trim(email))`. Une chaîne vide après nettoyage est traitée comme absente (`NULL`). La ligne source reste conservée même quand son courriel est partagé avec d'autres lignes : seule son association à `PERSONNE` est mutualisée.

Pour R12, seules les commandes `CONFIRMEE` consomment la capacité ; une commande `ANNULEE` ne la consomme pas. Le trigger verrouille chaque panier avant de contrôler la somme. Pour une réservation multi-panier, l'appelant doit préverrouiller les paniers par identifiant croissant, puis écrire toutes les commandes dans la même transaction. Si une seule ligne échoue, l'appelant annule toute l'opération ; cet ordre de verrouillage réduit les interblocages.

## 3. Cardinalités du MCD

Le diagramme conceptuel est [01_mcd.puml](./01_mcd.puml).

| Association | Cardinalités | Interprétation |
|---|---|---|
| `SITE` — `CLIENT_SOURCE` | Un client source a exactement un site d'origine ; un site peut avoir zéro à plusieurs clients source. | Préserve le rattachement du CSV. |
| `PERSONNE` — `CLIENT_SOURCE` | Une ligne source identifie exactement une personne ; une personne correspond à une ou plusieurs lignes source. | Les doublons de courriel normalisé partagent une personne ; chaque ligne sans courriel reçoit une personne distincte. |
| `SITE` — `PANIER` | Un panier appartient à exactement un site ; un site peut proposer zéro à plusieurs paniers. | R04. |
| `CLIENT_SOURCE` — `COMMANDE` | Une commande a exactement un client source ; un client source peut avoir zéro à plusieurs commandes. | R06. La référence source est conservée, même si plusieurs clients source représentent la même personne. |
| `PANIER` — `COMMANDE` | Une commande concerne exactement un panier ; un panier peut avoir zéro à plusieurs commandes. | R06. |
| `GROUPE` — `COMMANDE` | Une commande appartient à zéro ou un groupe ; un groupe peut contenir zéro à plusieurs commandes. | R11. |
| `PERSONNE` — `PERSONNE` (parrainage) | Un filleul a zéro ou un parrain ; une personne peut parrainer zéro à plusieurs personnes. | Extension facultative, sans faits préremplis. |

`COMMANDE` est l'association porteuse entre `CLIENT_SOURCE` et `PANIER` : elle porte la date, la quantité, le montant et le statut, et possède son identifiant source. Un groupe peut engager plusieurs sites via les paniers de ses commandes. Cette relation est dérivable et n'est donc pas stockée une seconde fois dans une table `GROUPE_SITE`.

## 4. Modèle relationnel cible

Le SGBD retenu pour le DDL est Oracle. Le modèle logique ci-dessous emploie des types génériques ; leur traduction Oracle est `NUMBER(19,0)` pour les identifiants source, `VARCHAR2(... CHAR)` pour les textes, `TIMESTAMP` pour les dates, `NUMBER` avec un `CHECK` d'intégralité pour les quantités/capacités/durées, et `NUMBER(12,2)` pour les montants. Les attributs source de profil sont conservés sans imposer une valeur non documentée ; le courriel est nullable.

Notation : `PK` clé primaire, `FK` clé étrangère, `UQ` unicité, `NN` obligatoire, `CK` contrôle local.

```text
SITE(
  id_site BIGINT PK_SITE,
  nom VARCHAR NN,
  ville VARCHAR NN,
  role VARCHAR NN CK_SITE_ROLE
)

PERSONNE(
  id_personne BIGINT PK_PERSONNE,
  courriel_normalise VARCHAR NULL UQ_PERS_EMAIL_NORM,
  id_personne_parrain BIGINT NULL FK_PERS_PARRAIN -> PERSONNE.id_personne
)

CLIENT_SOURCE(
  id_client_source BIGINT PK_CLIENT_SOURCE,  -- id_client du CSV
  id_site_origine BIGINT NN FK_CS_SITE -> SITE.id_site,
  id_personne BIGINT NN FK_CS_PERSONNE -> PERSONNE.id_personne,
  nom_source VARCHAR NULL,
  prenom_source VARCHAR NULL,
  email_source VARCHAR NULL,
  telephone_source VARCHAR NULL,
  ville_source VARCHAR NULL,
  date_inscription_source TIMESTAMP NULL
)

PANIER(
  id_panier BIGINT PK_PANIER,                -- id_panier du CSV
  id_site BIGINT NN FK_PANIER_SITE -> SITE.id_site,
  libelle VARCHAR NN,
  categorie VARCHAR NN,
  debut TIMESTAMP NN,
  duree_minutes INTEGER NN CK_PANIER_DUREE_POS,
  capacite INTEGER NN CK_PANIER_CAPACITE_POS,
  prix_unitaire NUMERIC(12,2) NN
)

GROUPE(
  id_groupe BIGINT PK_GROUPE                 -- id_groupe source distinct non nul
)

COMMANDE(
  id_commande BIGINT PK_COMMANDE,            -- id_commande du CSV
  id_client_source BIGINT NN FK_CMD_CLIENT -> CLIENT_SOURCE.id_client_source,
  id_panier BIGINT NN FK_CMD_PANIER -> PANIER.id_panier,
  id_groupe BIGINT NULL FK_CMD_GROUPE -> GROUPE.id_groupe,
  date_commande TIMESTAMP NN,
  nb_places INTEGER NN CK_CMD_QTY_POS,
  montant NUMERIC(12,2) NN CK_CMD_AMOUNT_NONNEG,
  statut VARCHAR NN CK_CMD_STATUS
)
```

Le modèle garde les identifiants source comme clés primaires parce qu'ils sont uniques dans les fichiers audités et que les commandes les référencent directement. Si plusieurs systèmes sources sont ajoutés, il faudra élargir l'identité source (par exemple `(systeme_source, id_source)`) sans écraser les identifiants d'origine.

### Contraintes locales nommées

| Nom proposé | Relation | Contrôle |
|---|---|---|
| `PK_SITE`, `PK_PERSONNE`, `PK_CLIENT_SOURCE`, `PK_PANIER`, `PK_GROUPE`, `PK_COMMANDE` | Relations correspondantes | Identifiant de chaque ligne. |
| `UQ_PERS_EMAIL_NORM` | `PERSONNE` | Unicité de `courriel_normalise` lorsqu'il est non nul ; Oracle autorise plusieurs valeurs nulles. |
| `FK_PERS_PARRAIN`, `CK_PERS_PARRAIN_DIFF` | `PERSONNE` | Parrain existant et auto-parrainage interdit. |
| `FK_CS_SITE`, `FK_CS_PERSONNE` | `CLIENT_SOURCE` | Site d'origine et personne existants. |
| `FK_PANIER_SITE` | `PANIER` | Site existant. |
| `FK_CMD_CLIENT`, `FK_CMD_PANIER`, `FK_CMD_GROUPE` | `COMMANDE` | Client source, panier et groupe existants. |
| `CK_SITE_ROLE` | `SITE` | Rôle du domaine retenu (`SIEGE`, `SITE`). |
| `CK_PERS_EMAIL_NORM` | `PERSONNE` | Courriel déjà nettoyé et en minuscules. |
| `CK_PANIER_CAPACITE_POS`, `CK_PANIER_DUREE_POS` | `PANIER` | Capacité et durée positives et entières. |
| `CK_CMD_QTY_POS` | `COMMANDE` | `nb_places` positif et entier. |
| `CK_CMD_AMOUNT_NONNEG` | `COMMANDE` | `montant >= 0`. |
| `CK_CMD_STATUS` | `COMMANDE` | Statut dans (`CONFIRMEE`, `ANNULEE`). |
| `NN_*` | Colonnes obligatoires | Contraintes `NOT NULL` nommées dans le DDL. |

Les règles R08 et R12 ne peuvent pas être garanties par un `CHECK` portant sur une seule ligne. Le DDL Oracle utilise `TRG_CMD_R08` pour comparer la date à celle du panier et `TRG_CMD_CAPACITE`, un trigger composé, pour contrôler après chaque instruction la somme des places confirmées. Le trigger verrouille le panier avant le contrôle afin de sérialiser les réservations concurrentes. `TRG_PANIER_GARDE` empêche ensuite de modifier le début ou la capacité d'un panier de façon à invalider des commandes existantes.

L'atomicité d'une réservation de groupe reste une responsabilité de la transaction appelante : si une ligne échoue, elle doit annuler toute l'opération avec `ROLLBACK` (ou `ROLLBACK TO SAVEPOINT`). Le DDL ne prétend pas rendre plusieurs instructions SQL indépendantes automatiquement atomiques. Le contrôle de R03 implique également une résolution déterministe à l'ingestion : `UQ_PERS_EMAIL_NORM` empêche deux personnes d'avoir le même courriel normalisé, mais ne fusionne pas automatiquement les lignes source.

## 5. Normalisation de la 1NF à la 3NF

### Forme initiale à plat

Pour expliquer la décomposition, on considère une vue de chargement obtenue en joignant une ligne de commande à son client, son panier et son site. Elle contient une ligne par commande, par exemple :

```text
COMMANDE_PLATE(
  id_commande, date_commande, nb_places, montant, statut, id_groupe,
  id_client, nom_client, prenom_client, email, telephone, ville_client,
  date_inscription, id_site_client, nom_site_client, ville_site_client, role_site,
  id_panier, libelle_panier, categorie_panier, debut_panier, duree_minutes,
  capacite, prix_unitaire, id_site_panier, nom_site_panier, ville_site_panier,
  role_site_panier
)
```

Cette vue est seulement un support de raisonnement : elle ne remplace ni ne modifie les CSV sources. Elle répète les informations du client à chaque commande, celles du panier à chaque commande, et celles du site dans les deux rattachements.

### 1NF — valeurs atomiques

Chaque cellule contient une valeur unique et chaque ligne est identifiable par `id_commande`. Les attributs multivalués éventuels doivent être séparés, et les listes ne sont pas stockées dans une colonne. La donnée source ne présente pas de liste de commandes dans une même cellule ; le modèle garde néanmoins une commande par ligne.

### 2NF — dépendance complète de la clé

La clé de `COMMANDE_PLATE` est simple (`id_commande`) : il n'existe donc pas de dépendance partielle à une partie de clé, et la relation satisfait déjà la 2NF une fois la 1NF établie. Cette étape ne suffit pas à supprimer les répétitions : par exemple, les informations du client ne dépendent que de `id_client`, pas du fait qu'une commande précise existe.

### 3NF — suppression des dépendances transitives

Dépendances fonctionnelles principales retenues :

```text
id_site          -> nom_site, ville_site, role
id_client_source -> id_site_origine, id_personne, attributs_source_client
id_panier        -> id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire
id_groupe        -> (aucun autre attribut fourni)
id_commande      -> id_client_source, id_panier, id_groupe,
                    date_commande, nb_places, montant, statut
id_personne      -> courriel_normalise, id_personne_parrain
courriel_normalise -> id_personne (seulement si non nul et normalisé)
```

La décomposition en `SITE`, `PERSONNE`, `CLIENT_SOURCE`, `PANIER`, `GROUPE` et `COMMANDE` place chaque attribut descriptif avec la clé dont il dépend. Les attributs d'identité issus du CSV restent dans `CLIENT_SOURCE` afin de préserver les divergences et la provenance ; la relation à `PERSONNE` porte la résolution d'identité. `id_site` de `PANIER` et `id_site_origine` de `CLIENT_SOURCE` référencent `SITE` au lieu de recopier ses libellés.

Les relations obtenues sont en 3NF sous les dépendances indiquées : les attributs non-clés dépendent de la clé, de toute la clé et de rien d'autre qu'une clé. Le parrainage est une FK réflexive et n'ajoute pas de données historiques. La liste des sites d'un groupe est dérivée des commandes et paniers, afin d'éviter une copie incohérente de cette association.

Fichier à plat réel, preuves de la décomposition et de la reconstruction : voir [Normalisation démontrée](./05_normalisation_demontree.md).

Une seule copie calculée est ajoutée volontairement à ce modèle, pour le suivi commercial : voir [Dénormalisation mesurée](./04_denormalisation_mesuree.md).

## 6. Cas d'acceptation et de refus à matérialiser dans les tests

| Cas | Résultat attendu | Preuve / mécanisme |
|---|---|---|
| Insérer une commande avec client, panier, montant et quantité valides, date au plus égale au début, et capacité disponible. | Acceptée. | Confirmation de la ligne créée. |
| Insérer une commande avec un client source ou un panier inexistant. | Refusée. | Violation de `FK_CMD_CLIENT` ou `FK_CMD_PANIER`. |
| Insérer une quantité nulle, négative ou fractionnaire. | Refusée. | `CK_CMD_QTY_POS`. |
| Insérer un montant négatif. | Refusée. | `CK_CMD_AMOUNT_NONNEG`. |
| Insérer un statut hors domaine. | Refusée. | `CK_CMD_STATUS`. |
| Insérer une commande datée après le début du panier. | Refusée. | `TRG_CMD_R08`. |
| Ajouter une réservation qui ferait dépasser la capacité confirmée du panier. | Refusée sans sur-réservation. | Transaction sérialisée et contrôle de la somme des `nb_places` confirmées. |
| Soumettre un groupe multi-sites dont un panier manque de capacité. | Opération refusée ; après rollback de la transaction, aucune réservation partielle ne reste. | `TRG_CMD_CAPACITE` et rollback de la transaction complète. |
| Importer deux clients source avec le même courriel normalisé non nul. | Deux lignes source conservées, associées à la même personne. | Correspondance source-personne. |
| Importer deux clients source sans courriel. | Deux personnes distinctes ; aucune fusion. | Deux identifiants `id_personne` distincts. |

## 7. DDL Oracle et validation sur schéma vide

Le script [01_schema_oracle.sql](../../sql/01_schema/01_schema_oracle.sql) crée les six tables, leurs contraintes nommées et les trois triggers interlignes. Il ne contient pas de `DROP` : l'exécuter dans un schéma Oracle vide. Le propriétaire du schéma doit avoir `CREATE SESSION`, `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE TRIGGER` et un quota sur son tablespace. Les rôles source `siège` et `site` doivent être normalisés à `SIEGE` et `SITE` lors du chargement.

Les scripts de preuve sont [oracle_verify_schema.sql](../../tests/validation/oracle_verify_schema.sql), qui vérifie six tables, 40 contraintes actives, trois triggers valides et zéro ligne, et [oracle_constraints_test.sql](../../tests/validation/oracle_constraints_test.sql), qui exécute des cas d'acceptation/refus puis annule les données synthétiques.

Depuis la racine du dépôt, connecté en SQL*Plus au propriétaire du schéma vide :

```sql
@sql/01_schema/01_schema_oracle.sql
@tests/validation/oracle_verify_schema.sql
@tests/validation/oracle_constraints_test.sql
```

Validation exécutée dans un schéma neuf sur Oracle AI Database 26ai Free 23.26.4.0.0 :

- DDL : six tables et trois triggers créés sans erreur.
- Vérification du schéma : `ACCEPTE: 6 tables, 40 contraintes nommees et 3 triggers valides; 0 ligne.`
- Tests : commandes valides acceptées ; 17 cas invalides refusés avec le CHECK, UNIQUE, FK ou trigger attendu. Le test de réservation groupée confirme qu'après le refus d'une ligne, le `ROLLBACK TO SAVEPOINT` ne laisse aucune commande partielle.
- Vérification finale : les six tables sont de nouveau vides après le `ROLLBACK` des données synthétiques.
