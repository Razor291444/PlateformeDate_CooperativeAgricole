# Modélisation relationnelle et normalisation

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

Pour R12, seules les commandes `CONFIRMEE` consomment la capacité ; une commande `ANNULEE` ne la consomme pas. Une transaction de réservation verrouille les paniers concernés, vérifie les capacités puis écrit toutes les commandes du groupe. Si une seule ligne échoue, toute la transaction est annulée. En multi-panier, les verrous sont pris dans un ordre stable pour réduire les interblocages.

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

Types indicatifs, à traduire vers le SGBD retenu : identifiants `BIGINT`, libellés/catégories `VARCHAR`, dates métier `TIMESTAMP`, courriels `VARCHAR`, quantités/capacités/durées `INTEGER`, montants `NUMERIC(12,2)`. Les attributs source de profil sont conservés sans imposer une valeur non documentée ; le courriel est nullable.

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
  courriel_normalise VARCHAR NULL UQ_PERSONNE_EMAIL_NORM,
  id_personne_parrain BIGINT NULL FK_PERSONNE_PARRAIN -> PERSONNE.id_personne
)

CLIENT_SOURCE(
  id_client_source BIGINT PK_CLIENT_SOURCE,  -- id_client du CSV
  id_site_origine BIGINT NN FK_CLIENT_SITE -> SITE.id_site,
  id_personne BIGINT NN FK_CLIENT_PERSONNE -> PERSONNE.id_personne,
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
  duree_minutes INTEGER NN CK_PANIER_DUREE_POSITIVE,
  capacite INTEGER NN CK_PANIER_CAPACITE_POSITIVE,
  prix_unitaire NUMERIC(12,2) NN
)

GROUPE(
  id_groupe BIGINT PK_GROUPE                 -- id_groupe source distinct non nul
)

COMMANDE(
  id_commande BIGINT PK_COMMANDE,            -- id_commande du CSV
  id_client_source BIGINT NN FK_COMMANDE_CLIENT -> CLIENT_SOURCE.id_client_source,
  id_panier BIGINT NN FK_COMMANDE_PANIER -> PANIER.id_panier,
  id_groupe BIGINT NULL FK_COMMANDE_GROUPE -> GROUPE.id_groupe,
  date_commande TIMESTAMP NN,
  nb_places INTEGER NN CK_COMMANDE_NB_PLACES_POSITIF,
  montant NUMERIC(12,2) NN CK_COMMANDE_MONTANT_NON_NEGATIF,
  statut VARCHAR NN CK_COMMANDE_STATUT
)
```

Le modèle garde les identifiants source comme clés primaires parce qu'ils sont uniques dans les fichiers audités et que les commandes les référencent directement. Si plusieurs systèmes sources sont ajoutés, il faudra élargir l'identité source (par exemple `(systeme_source, id_source)`) sans écraser les identifiants d'origine.

### Contraintes locales nommées

| Nom proposé | Relation | Contrôle |
|---|---|---|
| `PK_SITE`, `PK_PERSONNE`, `PK_CLIENT_SOURCE`, `PK_PANIER`, `PK_GROUPE`, `PK_COMMANDE` | Relations correspondantes | Identifiant de chaque ligne. |
| `UQ_PERSONNE_EMAIL_NORM` | `PERSONNE` | Unicité de `courriel_normalise` lorsqu'il est non nul ; les valeurs nulles restent multiples. |
| `FK_PERSONNE_PARRAIN` | `PERSONNE` | Parrain existant ; ajouter `CK_PERSONNE_PARRAIN_DIFF` pour interdire l'auto-parrainage. |
| `FK_CLIENT_SITE`, `FK_CLIENT_PERSONNE` | `CLIENT_SOURCE` | Site d'origine et personne existants. |
| `FK_PANIER_SITE` | `PANIER` | Site existant. |
| `FK_COMMANDE_CLIENT`, `FK_COMMANDE_PANIER`, `FK_COMMANDE_GROUPE` | `COMMANDE` | Client source, panier et groupe existants. |
| `CK_SITE_ROLE` | `SITE` | Rôle du domaine retenu (`SIEGE`, `SITE`). |
| `CK_PANIER_CAPACITE_POSITIVE`, `CK_PANIER_DUREE_POSITIVE` | `PANIER` | Capacité et durée strictement positives. |
| `CK_COMMANDE_NB_PLACES_POSITIF` | `COMMANDE` | `nb_places >= 1`. |
| `CK_COMMANDE_MONTANT_NON_NEGATIF` | `COMMANDE` | `montant >= 0`. |
| `CK_COMMANDE_STATUT` | `COMMANDE` | Statut dans (`CONFIRMEE`, `ANNULEE`). |

Les règles R08 et R12 ne peuvent pas être garanties par un `CHECK` portant sur une seule ligne : elles dépendent respectivement d'une autre table et d'un agrégat de commandes. Elles nécessitent un trigger ou une procédure transactionnelle, avec verrouillage des paniers pour R12. Le contrôle de R03 implique aussi une résolution déterministe à l'ingestion : le `UNIQUE` empêche deux personnes d'avoir le même courriel normalisé, mais ne fusionne pas automatiquement les lignes source.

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

## 6. Cas d'acceptation et de refus à matérialiser dans les tests

| Cas | Résultat attendu | Preuve / mécanisme |
|---|---|---|
| Insérer une commande avec client, panier, montant et quantité valides, date au plus égale au début, et capacité disponible. | Acceptée. | Confirmation de la ligne créée. |
| Insérer une commande avec un client source ou un panier inexistant. | Refusée. | Violation de `FK_COMMANDE_CLIENT` ou `FK_COMMANDE_PANIER`. |
| Insérer une quantité nulle ou négative. | Refusée. | `CK_COMMANDE_NB_PLACES_POSITIF`. |
| Insérer un montant négatif. | Refusée. | `CK_COMMANDE_MONTANT_NON_NEGATIF`. |
| Insérer un statut hors domaine. | Refusée. | `CK_COMMANDE_STATUT`. |
| Insérer une commande datée après le début du panier. | Refusée. | Trigger/procédure contrôlant R08. |
| Ajouter une réservation qui ferait dépasser la capacité confirmée du panier. | Refusée sans sur-réservation. | Transaction sérialisée et contrôle de la somme des `nb_places` confirmées. |
| Soumettre un groupe multi-sites dont un panier manque de capacité. | Toutes les commandes du groupe sont annulées ; aucune réservation partielle ne reste. | État avant/après et rollback de la transaction complète. |
| Importer deux clients source avec le même courriel normalisé non nul. | Deux lignes source conservées, associées à la même personne. | Correspondance source-personne. |
| Importer deux clients source sans courriel. | Deux personnes distinctes ; aucune fusion. | Deux identifiants `id_personne` distincts. |

Ces résultats sont les attentes de test du modèle ; les scripts DDL, triggers/procédures et l'exécution des tests seront propres au SGBD choisi.
