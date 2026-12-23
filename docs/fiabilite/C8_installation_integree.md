# C8 : installation intégrée sur une base neuve

**Statut au 23/12/2026.** L'installation est validée sur Oracle 26ai pour tout ce qui existe dans le dépôt : schéma de Ruben, chargement de Yasmine, C1 à C7. **C8 n'est pas terminée pour le projet entier** : la distribution, MongoDB, les usages NoSQL et l'optimisation n'ont pas encore été livrés (voir [Contributions](#6-contributions-examinées)).

Procédure pas à pas : [docker/integration](../../docker/integration/README.md).

## 1. Principe

Un seul lanceur, [`installer.sh`](../../scripts/installation/installer.sh), exécute 21 étapes dans l'ordre et s'arrête à la première erreur. Il lit aussi la sortie de chaque étape : SQL\*Plus peut rendre un code 0 malgré une erreur. L'avancement est gardé dans la table `ETAPE_INSTALLATION`.

| Code de retour | Sens |
|---|---|
| 0 | Réussi |
| 1 | Échec ou refus, l'étape est indiquée |
| 2 | Paramètre, fichier ou mot de passe manquant ; Oracle 11g |
| 3 | Déjà installé, rien n'est modifié |

## 2. Ordre et dépendances

| Étape | Contenu | Compte | Pourquoi à cette place | Reprise |
|---|---|---|---|---|
| 0 | Prérequis : 26ai, option de C7, schéma vide, rôles et comptes libres | admin, propriétaire | Rien n'est créé avant | - |
| 1 | `01_schema_oracle.sql` (Ruben), puis son contrôle | propriétaire | Tables et triggers de base | Non : base neuve |
| 2 | Staging (Yasmine) | propriétaire | | Oui |
| 3 | Quatre CSV par SQL\*Loader | propriétaire | Retours chariot de Windows retirés d'abord | Depuis l'étape 2 |
| 4 | Audit des rejets (Yasmine) | propriétaire | Lit le staging | Oui |
| 5 | `03_load_target.sql` (Yasmine) | propriétaire | Désactive puis réactive deux triggers : avant C1 et C3 | Seulement si rien n'est chargé |
| 6 | Contrôles, C1 à C9, dix requêtes | propriétaire | Avant toute autre écriture | Oui |
| 7 | C1-C2 : audit, séquences, package | propriétaire | Les séquences partent du plus grand identifiant chargé | Oui |
| 8 | C3 : trigger de capacité | propriétaire | Remplace celui du schéma | Oui |
| 9 | C6 : rôles | admin | | Oui |
| 10-11 | C6 : vues, `COMPTE_SITE`, privilèges | propriétaire | Le package doit exister | Oui |
| 12 | C7 : règles de sécurité | propriétaire | Lisent `COMPTE_SITE` | Oui |
| 13-18 | Six comptes métier | admin | Les rôles doivent exister | Oui |
| 19 | Sites autorisés | propriétaire | Avant d'activer C7 | Oui |
| 20 | C7 : activation des politiques | admin | En dernier : elles filtrent tout le reste | Oui |
| 21 | Vérification finale | les deux | | Oui |

Ne sont **pas** lancés dans ce schéma : `00_compat_11g.sql` (réservé à 11g), les variantes non protégées de C4 et les démonstrations de `tests/`.

## 3. Comptes et mots de passe

| Compte | Rôle | Sites autorisés |
|---|---|---|
| `AGENT_ANGERS`, `AGENT_LAVAL`, `AGENT_LE_MANS` | agent de site | le sien |
| `OPERATEUR_COOP` | opérateur | les quatre |
| `ANALYSTE_COOP` | analyste | les quatre, en statistiques |
| `AUDITEUR_COOP` | auditeur | aucun, il ne lit que le journal |

Les mots de passe viennent de `.env`, avec au moins 12 caractères. Les comptes sont créés par l'outil de C6 : le mot de passe n'apparaît ni dans du SQL ni sur une ligne de commande. Les huit secrets ont été cherchés dans les journaux et les preuves : aucun n'a été trouvé.

## 4. Relance et reprise

- **Déjà installé** : `installer` et `reprendre` sont refusés (code 3). L'empreinte des données, des droits et des objets reste identique.
- **Échec ou interruption** : corriger, puis `reprendre`. Les étapes réussies ne sont pas rejouées, sauf le staging si le chargement des CSV a échoué.
- **Étape 1 ou 5 en échec** : chaque `CREATE` est validé aussitôt par Oracle, et le chargement valide une partie de son travail en route. Un `ROLLBACK` ne suffit pas. Le lanceur refuse et demande une base neuve ; il ne vide et ne supprime jamais rien.

Essayé sur une autre base neuve : interruption pendant l'étape 3, mot de passe trop court, mot de passe refusé à l'étape 18, puis reprise jusqu'au bout. Le résultat est identique à l'installation directe ([trace](../preuves/ahmed/c8/oracle26ai_interruption_et_reprise.txt)).

## 5. Résultats

| Vérification | Attendu | Observé | Preuve |
|---|---|---|---|
| Environnement neuf | Volume absent, puis schéma vide | Volume créé le 23/12/2026, 0 objet | [C8_01](../preuves/ahmed/c8/C8_01_environnement_neuf.png) |
| Installation | 21 étapes | 21 réussies en 98 s | [C8_02](../preuves/ahmed/c8/C8_02_installation.png), [trace](../preuves/ahmed/c8/oracle26ai_installation.txt) |
| Fichiers source | 4, 20 537, 22 857, 370 099 lignes | identique, aucune ligne refusée par SQL\*Loader | [C8_03](../preuves/ahmed/c8/C8_03_chargement_et_controles.png) |
| Commandes | 369 745 chargées, 354 rejetées | identique ; mêmes identifiants (nombre et somme) que `commandes_rejetees.csv` | [trace](../preuves/ahmed/c8/oracle26ai_chargement_et_controles.txt) |
| Tables et staging comparés ligne à ligne | 0 différence | 0 | même trace |
| C1 à C9 | valeurs publiées par Yasmine | identiques, dont les 31 sur-réservations | même trace |
| Objets, contraintes, triggers | valides et actifs | 13 contrôles passés | [C8_04](../preuves/ahmed/c8/C8_04_objets_et_securite.png) |
| Droits | matrice C6, un rôle par compte | 13 droits sur 13, aucun droit direct | même capture |
| Politiques C7 | 4 | 4 actives, aucune en trop | même capture |
| Usage réel, C7 active | voir ci-dessous | 41 contrôles passés | [C8_05](../preuves/ahmed/c8/C8_05_test_metier_integre.png) |
| Non-régression sur cette base | C1 à C7, N1 à N3 | tout est passé | [trace](../preuves/ahmed/c8/oracle26ai_non_regression.txt) |
| Arrêt et redémarrage | données et comptes conservés | empreinte identique, tests métier repassés | [C8_06](../preuves/ahmed/c8/C8_06_bilan_final.png) |
| État final | aucun reste de test | 0 transaction, 0 verrou, 0 reste | [trace](../preuves/ahmed/c8/oracle26ai_etat_final.txt) |

**Test métier**, avec les vrais comptes : l'opérateur réserve sur trois sites ; un groupe impossible est refusé en entier ; `ROLLBACK` ne laisse rien ; le journal nomme `OPERATEUR_COOP`. Chaque agent ne voit que son site, et les trois totaux redonnent exactement l'ensemble des commandes. Pour prouver C7 sur les vraies données, `AGENT_ANGERS` reçoit un instant le droit de lire les tables : il ne voit que ses 169 686 commandes et aucune coordonnée. Ce droit est retiré, puis la matrice est recontrôlée.

L'installation photographiée précède un seul changement du lanceur : le contrôle des 12 caractères. La version finale a été exécutée en entier dans l'essai de reprise.

**Différences avec `storage-data`** : les données sont les mêmes (même empreinte). `storage-data` contient C1 à C3, mais ni les rôles C6 ni les politiques C7 dans `COOP`.

## 6. Contributions examinées

État des branches distantes au 23/12/2026.

| Contribution | Branche et SHA | Fichiers disponibles | Dépendances | Intégration | Validation |
|---|---|---|---|---|---|
| Ruben : L1, schéma | `main` `cf92f81` | MCD, modèle, dictionnaire, DDL | - | Étape 1 | Oui |
| Ruben : ADR-01 | `feat/architectureSQL` `782ed6f` | ADR en Markdown et PDF | - | Fusionné, auteur conservé | Document, non exécutable |
| Yasmine : L2 | `Yasmine-Branch` `d258f05` | Staging, chargement, C1 à C9, dix requêtes, rejets | Schéma | Étapes 2 à 6 | Oui |
| Ahmed : C1 à C7 | `feat/Fiabilité&sécurité` | Scripts, tests, preuves | Schéma et données | Étapes 7 à 20 | Oui |
| `l5-performance` | `f15f74c` | Aucun fichier de performance : identique à mon commit C3 | - | Rien à intégrer | - |

**Absent du dépôt** (non réalisé ici, non simulé) :

| Responsable | Manque |
|---|---|
| Ruben | Fichier à plat et scripts de normalisation (A5), dénormalisation (A6), deuxième ADR (A7) |
| Yasmine | Neuf captures C1 à C9, exports NoSQL, rapport assemblé |
| Amine | Performance (D1 à D3), distribution et panne d'un site (D4, D5), collection MongoDB shardée (D6), deux usages NoSQL (D7), CAP/PACELC (D8) |
| Ahmed | Partie de l'ADR sur les commandes groupées, relecture et version finale de sa partie du rapport |
| Équipe | Journal de bord, rapport, revue croisée |

Le cluster MongoDB de `storage-data` démarre, mais ne contient aucune donnée du projet. La réservation multi-sites se fait dans **une seule base centrale** : ce n'est pas une transaction distribuée.

## 7. Récapitulatif C1 à C8

| Tâche | Fichiers | Tests | Captures | Statut | Limites |
|---|---|---|---|---|---|
| C1-C2 | [audit et package](C1_C2_audit_et_commande_groupee.md) | `tests/validation/c1_*`, `c2_*` | `c1/`, `c2/` | Validé 26ai et 11g | L'audit est à suspendre lors d'un rechargement |
| C3 | [capacité](C3_capacite_paniers.md) | `c3_capacite_test.sql` | `c3/` | Validé 26ai et 11g | 31 dépassements historiques conservés ; limite sur `MERGE` |
| C4 | [concurrence](C4_concurrence.md) | `tests/concurrency/` | `c4/` | Validé 26ai et 11g | Attente limitée à 10 s |
| C5 | [annulations](C5_erreurs_et_annulations.md) | `tests/validation/c5/` | `c5/` | Validé 26ai et 11g | Pas de procédure d'annulation métier |
| C6 | [droits](C6_droits_acces.md) | `tests/validation/c6/` | `c6/` | Validé 26ai et 11g | Profils à valider par l'équipe |
| C7 | [sécurité par ligne](C7_securite_par_ligne.md) | `tests/validation/c7/` | `c7/` | Validé 26ai | Indisponible sur 11g XE |
| C8 | ce document | `tests/integration/` | `c8/` | Validé 26ai pour le périmètre présent | Projet incomplet, voir section 6 |

## 8. Limites

- Le lanceur vise l'Oracle 26ai du kit. Sur 11g, C1 à C6 ont été testées séparément, mais C7 n'existe pas : le lanceur refuse cette version.
- L'installation a été exécutée sur un seul ordinateur, sous Windows avec Docker Desktop.
- Le propriétaire et les administrateurs ne sont pas filtrés par C7.
- Il n'y a aujourd'hui ni vue matérialisée ni lien de base. Ceux d'Amine devront être revus : C7 ne protège pas une copie des données.

## 9. À transmettre

- **Yasmine.** Dans `02_audit_rejets.sql` et `04_verify.sql`, les titres `PROMPT --- … ---` finissent par un tiret. SQL\*Plus le lit comme une suite de ligne et avale le début de la requête suivante : 29 et 13 messages d'erreur, sans code d'échec. Il suffit de retirer ces tirets. Le lanceur le fait sur une copie temporaire ; les fichiers ne sont pas modifiés.
- **Yasmine.** L'audit des rejets a pris 365 s lors d'un essai, contre 3 s avec un index sur `STG_PANIERS(id_panier)`, à résultats identiques. Le lanceur pose cet index, puis le retire.
- **Ruben.** `TRG_PANIER_GARDE` refuse d'augmenter partiellement la capacité d'un panier déjà sur-réservé. Dans la CI, `COOP_CI` n'a pas `CREATE PROCEDURE` : C1 à C7 n'y sont pas testées.
- **Amine.** Ajouter ses scripts comme nouvelles étapes de `installer.sh`, après l'étape 8 pour ce qui lit les commandes.
