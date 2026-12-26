# C8 : installation intégrée sur une base neuve

**Statut au 24/12/2026.** Tout ce qui s'exécute dans les contributions reçues s'installe et a été testé **ensemble**, dans un environnement neuf : schéma de Ruben, chargement de Yasmine, C1 à C7, index, vue matérialisée, fragments de site, MongoDB et Neo4j d'Amine. **C8 n'est pas close.** Il manque des livrables et la revue croisée ; les conditions sont en [section 10](#10-conditions-pour-clore-c8).

Procédure pas à pas : [docker/integration](../../docker/integration/README.md).

## 1. Principe

Un seul lanceur, [`installer.sh`](../../scripts/installation/installer.sh), exécute 27 étapes dans l'ordre et s'arrête à la première erreur. Il lit aussi la sortie de chaque étape : SQL\*Plus peut rendre un code 0 malgré une erreur. L'avancement est gardé dans la table `ETAPE_INSTALLATION`.

| Code de retour | Sens |
|---|---|
| 0 | Réussi |
| 1 | Échec ou refus, l'étape est indiquée |
| 2 | Paramètre, fichier ou mot de passe manquant ; Oracle 11g |
| 3 | Déjà installé, rien n'est modifié |
| 4 | Reprise impossible : base neuve nécessaire, celle-ci est laissée telle quelle |

## 2. Ordre et dépendances

| Étape | Contenu | Compte | Pourquoi à cette place |
|---|---|---|---|
| 0 | Prérequis : 26ai, option de C7, schéma vide, rôles et comptes libres | admin, propriétaire | Rien n'est créé avant |
| 1 | `01_schema_oracle.sql` (Ruben), puis son contrôle | propriétaire | Tables et triggers de base |
| 2 | Staging (Yasmine) | propriétaire | |
| 3 | Quatre CSV par SQL\*Loader | propriétaire | Retours chariot de Windows retirés d'abord |
| 4 | Audit des rejets (Yasmine) | propriétaire | Lit le staging |
| 5 | `03_load_target.sql` (Yasmine) | propriétaire | Désactive puis réactive deux triggers : avant C1 et C3 |
| 6 | Contrôles, C1 à C9, dix requêtes | propriétaire | Avant toute autre écriture |
| 7 | C1-C2 : audit, séquences, package | propriétaire | Les séquences partent du plus grand identifiant chargé |
| 8 | C3 : trigger de capacité | propriétaire | Remplace celui du schéma |
| 9 | C6 : rôles | admin | |
| 10-11 | C6 : vues, `COMPTE_SITE`, privilèges | propriétaire | Le package doit exister |
| 12 | C7 : règles de sécurité | propriétaire | Lisent `COMPTE_SITE` |
| 13-18 | Six comptes métier | admin | Les rôles doivent exister |
| 19 | Sites autorisés | propriétaire | Avant d'activer C7 |
| 20 | C7 : activation des politiques | admin | En dernier : elles filtrent tout le reste |
| 21 | L5 : index `IX_CMD_PANIER_STATUT` | propriétaire | Instruction lue dans `06_places_apres.sql` d'Amine ; ses mesures ne sont pas lancées |
| 22 | L5, L3 : vue matérialisée | propriétaire | Définition d'Amine, par le script A6 qui refuse un nom déjà pris. Installée une seule fois |
| 23 | L6 : comptes et fragments de site | admin | Refus si un des trois comptes existe : le script d'Amine commence par les supprimer |
| 24 | L6 : clients par site | admin | Après 23 |
| 25 | L6 : liens et vue globale | propriétaire | Après 24 |
| 26 | L6, L7 : exports pour MongoDB et Neo4j | propriétaire | Dernière lecture des données |
| 27 | Vérification finale | les deux | |

**Ensuite, MongoDB**, avec trois commandes séparées : le cluster est un autre service. `mongo-charger` réutilise `01_creer_collections.js`, importe les exports, attend la répartition et compare les nombres de documents.

**Puis Neo4j**, avec deux commandes. `installer_neo4j.sh` réutilise `01_charger_graphe.cypher`, refuse une base déjà remplie et compare le graphe aux totaux d'Oracle.

**Privilèges ajoutés.** `COOP` reçoit `CREATE DATABASE LINK` et `CREATE VIEW` par le script d'Amine ; `CREATE MATERIALIZED VIEW` est contrôlé avant de commencer. Les comptes de site n'ont que `CREATE SESSION` et `CREATE TABLE`.

La reprise de chaque étape est décrite en [section 4](#4-relance-et-reprise).

Ne sont **pas** lancés par l'installation :

- `00_compat_11g.sql`, réservé à 11g ;
- les variantes non protégées de C4 et les démonstrations de `tests/` ;
- les mesures avant/après d'Amine, dont certaines suppriment l'index ou la vue ;
- la panne d'un site (`03_panne_site.sql`) ;
- A5 : ses tables sont des copies de démonstration, créées puis retirées par `executer_a5.sh`.

## 3. Comptes et mots de passe

| Compte | Rôle | Sites autorisés |
|---|---|---|
| `AGENT_ANGERS`, `AGENT_LAVAL`, `AGENT_LE_MANS` | agent de site | le sien |
| `OPERATEUR_COOP` | opérateur | les quatre |
| `ANALYSTE_COOP` | analyste | les quatre, en statistiques |
| `AUDITEUR_COOP` | auditeur | aucun, il ne lit que le journal |
| `SITE_ANGERS`, `SITE_LAVAL`, `SITE_LEMANS` | comptes techniques, aucun rôle | leurs propres fragments seulement |

Les mots de passe viennent de `.env`, avec au moins 12 caractères. Les comptes sont créés par l'outil de C6 : le mot de passe n'apparaît ni dans du SQL ni sur une ligne de commande. Les dix secrets ont été cherchés dans les textes SQL gardés par Oracle, l'audit, les journaux et les exports : aucun n'a été trouvé.

Les scripts de distribution écrivent, eux, le mot de passe entre guillemets dans un `CREATE USER` et un `CREATE DATABASE LINK`. L'installeur n'accepte donc pour ces trois comptes que des lettres et des chiffres, et répond aux invites de SQL\*Plus sans mettre de secret sur une ligne de commande.

## 4. Relance et reprise

**Pourquoi un `ROLLBACK` ne suffit pas.** Oracle valide chaque `CREATE`, `ALTER` ou `GRANT` aussitôt. Une étape interrompue peut donc laisser des tables, des rôles ou des comptes, alors que son succès n'est pas enregistré.

**Règle.** Avant toute action, `reprendre` examine les étapes non réussies :

- si une étape peut être rejouée sans risque, il repart de celle-ci ;
- sinon, il refuse avec le code 4, ne modifie rien et demande une base neuve.

Pour les rôles et les comptes, un nom identique ou un statut `DEBUT` ne prouve pas que l'objet vient de cette installation. **Aucun n'est donc réutilisé, modifié ou supprimé.** Dès qu'un nom des étapes 9 ou 13 à 18 encore à faire existe dans la base, la reprise entière est refusée, même si cette étape n'a jamais commencé.

| Étape | Interrompue avant tout effet | Interrompue après des effets partiels ou complets |
|---|---|---|
| Prérequis | Relancer `installer` | - |
| 1. Schéma | Base neuve | **Base neuve** |
| 2. Staging | Reprise | Reprise : les tables `STG_*` sont recréées |
| 3. CSV | Reprise à l'étape 2 | Reprise à l'étape 2 |
| 4. Audit, 6. Contrôles | Reprise | Reprise : lecture seule, sauf un index temporaire remplacé |
| 5. Tables cibles | Reprise, si `SITE` est vide | **Base neuve** dès que des lignes sont validées |
| 7. C1-C2, 8. C3 | Reprise | Reprise : objets de `COOP` complétés ou remplacés |
| 9. Rôles | Reprise, si aucun des quatre noms n'existe | **Base neuve** |
| 10, 11, 12. Vues, privilèges, règles | Reprise | Reprise : `CREATE OR REPLACE` et `GRANT` répétables |
| 13 à 18. Comptes | Reprise, si le nom n'existe pas | **Base neuve** |
| 19. Sites | Reprise | Reprise : seules les lignes absentes sont ajoutées |
| 20. Politiques | Reprise | Reprise : les politiques C7 de cette étape sont retirées, puis remises |
| 21, 24, 25, 26. Index, clients, liens, exports | Reprise | Reprise : `IF NOT EXISTS`, ou objets recréés |
| 22. Vue matérialisée | Reprise, si elle n'existe pas | **Base neuve** |
| 23. Comptes et fragments | Reprise, si aucun des trois noms n'existe | **Base neuve** |
| 27. Vérification | Reprise | Reprise : lecture seule |

**Cas d'un mot de passe refusé.** L'outil de C6 refuse avant de créer le compte, ou retire celui qu'il vient de créer après avoir vérifié son numéro interne. Le nom reste libre : la reprise est possible après correction.

**Succès vérifié.** Les étapes 9 et 13 à 18 ne sont déclarées réussies qu'après relecture : rôles présents avec `CREATE SESSION` seulement, compte ouvert avec son seul rôle.

**Déjà installé.** `installer` et `reprendre` sont refusés (code 3), sans aucun changement.

**Après un refus.** Garder la base pour le diagnostic et en créer une autre, avec un autre projet Compose et un autre port : [commandes](../../docker/integration/README.md#après-un-refus-de-reprise). Aucun volume n'est supprimé automatiquement.

### Essais de reprise

[`executer_c8_reprise.sh`](../../tests/integration/executer_c8_reprise.sh) provoque de vraies interruptions, dans un projet Compose d'essai. Un trigger temporaire arrête la session Oracle à un instant choisi ([`c8_pause.sql`](../../tests/integration/c8_pause.sql)), puis l'installeur est tué par `KILL`. La table de suivi n'est jamais modifiée à la main, et le lanceur n'a aucun mode de test. Chaque scénario a sa propre base, clonée au même point de l'installation.

| Scénario | Attendu | Observé |
|---|---|---|
| A. Tué après le premier rôle | Refus | Code 4 ; `ROLE_COOP_ANALYSTE` conservé, aucun autre rôle, aucune étape exécutée |
| A2. Erreur Oracle après le premier rôle | Refus dès l'échec | Code 4, puis code 4 à la reprise ; rôle conservé |
| B1. Compte créé et actif, succès non enregistré | Refus | Code 4 ; même compte, mêmes droits, même mot de passe |
| B2. Compte encore verrouillé et sans rôle | Refus | Code 4 ; compte inchangé |
| C1. Rôle étranger avant l'installation | Refus | Code 1, `ORA-20904` ; rôle inchangé, schéma toujours vide |
| C2. Compte étranger `AGENT_LAVAL` | Refus | Code 4 ; compte, droits et mot de passe inchangés |
| C3. Rôle étranger pendant l'arrêt | Refus | Code 4 ; rôle inchangé |
| D. Tué pendant le chargement des CSV | Reprise | Reprise à l'étape 2 |
| D. Mot de passe refusé à l'étape 18 | Reprise après correction | Code 1, compte absent ; installation terminée ensuite |
| D. Étapes 4, 7, 8, 10, 11, 12, 19 et 20 tuées après leurs effets | Reprise | Rejouées ; vérification finale conforme |
| E. Installation terminée | Refus | Code 3 deux fois, état identique |
| F. Étapes 1 et 5 tuées après leurs effets | Refus | Code 4 ; 369 745 commandes conservées |

Les 77 contrôles sont passés le 23/12. **Le 24/12, la suite a été rejouée avec l'installeur à 27 étapes : 82 contrôles passés** ([trace](../preuves/ahmed/c8/C8_17_reprise_nouvel_installeur.txt)), dont la reprise des étapes 21, 24, 25 et 26. Le refus à l'étape 23 a aussi été observé sur une vraie erreur de mise au point ([trace](../preuves/ahmed/c8/C8_17_refus_reel_etape_23.txt)). Preuves du 23/12 : [synthèse](../preuves/ahmed/c8/C8_07_reprise_refusee.png), [trace complète](../preuves/ahmed/c8/correctif_reprise_tests.txt), [installation normale avec le lanceur corrigé](../preuves/ahmed/c8/correctif_reprise_installation_normale.txt).

La [première trace de reprise](../preuves/ahmed/c8/oracle26ai_interruption_et_reprise.txt) reste valable, mais elle ne couvrait ni les rôles ni les comptes créés partiellement : la documentation les présentait à tort comme toujours reprenables.

**Ancienne installation.** Une base installée par le lanceur à 21 étapes est reconnue et laissée telle quelle : pour l'ensemble complet, utiliser une base neuve.

## 5. Résultats

### Version réunie avec `main`, le 26/12/2026

`main` contient depuis le 25/12 la PR 83 de Yasmine (`ebc9146`). Elle a été fusionnée dans `feat/Fiabilité&sécurité`, sans conflit ni retouche de ses fichiers, puis tout a été rejoué dans un projet neuf, `coop-pr`. **C'est la version de référence.**

| Vérification | Observé | Preuve |
|---|---|---|
| 27 étapes Oracle, contrôles C1 à C9 compris | 95 s, toutes réussies | [C8_25](../preuves/ahmed/c8/C8_25_installation_version_reunie.png), [trace](../preuves/ahmed/c8/C8_25_installation_version_reunie.txt) |
| Corrections de Yasmine | Q7 conforme, `04_verify.sql` sans erreur, triggers actifs après un chargement en échec, exports identiques au dépôt | [trace](../preuves/ahmed/c8/C8_26_corrections_chargement.txt) |
| MongoDB et Neo4j | Chargements conformes, usages d'Amine relancés, mêmes totaux et mêmes recommandations qu'Oracle | [trace](../preuves/ahmed/c8/C8_27_mongodb_neo4j.txt) |
| C1 à C7, N1 à N3, A5, A6, vérification et relance | Toutes les suites passées | [trace](../preuves/ahmed/c8/C8_28_toutes_les_suites.txt) |
| Accès, secrets, index, usage réel, panne de Laval | Tout est passé | [trace](../preuves/ahmed/c8/C8_29_integration.txt) |

Le volume visible en haut de C8_25 venait d'être créé par un premier lancement interrompu avant l'étape 1 ; l'installeur a vérifié que le schéma était vide.

**Q7 a changé de sens.** Elle cumule maintenant les places de chaque client par panier ; avant, elle retenait la plus grosse commande. Le résultat change pour 325 paniers sur 22 857. La nouvelle requête est comparée à un calcul indépendant : 108 023 lignes, 0 différence. **Les mesures d'Amine** (`03_q7_avant.sql`, `04_q7_apres.sql`, 109 349 commandes) **portent sur l'ancienne requête** : elles restent exactes pour elle, mais ne valident pas la nouvelle.

**Contrôle de connexion corrigé.** `executer_non_regression.sh` ignorait un échec de sa première connexion : les traces C8_14 et C8_24 montrent `SP2-0751` à cet endroit, alors que les tests suivants se connectaient bien. Le script s'arrête maintenant si la connexion échoue.

### Installation complète avec Neo4j, le 24/12/2026

Projet neuf `coop-commun-d`, Oracle 26ai Free 23.26.4, MongoDB 8.0 et Neo4j 5.26 Community (`sha256:1d8d1846…`).

| Vérification | Observé | Preuve |
|---|---|---|
| 27 étapes Oracle | 87 s, toutes réussies | [C8_22](../preuves/ahmed/c8/C8_22_installation_avec_neo4j.png) |
| Neo4j : graphe | 20 472 personnes, 22 857 paniers, 340 340 achats, identiques à Oracle ; aucune coordonnée | [C8_23](../preuves/ahmed/c8/C8_23_neo4j.png) |
| Neo4j : recommandation d'Amine | Cinq paniers, 0 différence avec la même question posée en SQL | même capture |
| MongoDB | Chargement et mesures réussis | [trace](../preuves/ahmed/c8/C8_24_mongodb.txt) |
| Accès, secrets, index, usage réel, panne de Laval | Tout est passé | [trace](../preuves/ahmed/c8/C8_24_integration.txt) |
| C1 à C7, A5, A6, vérification et relance | Toutes les suites passées | [trace](../preuves/ahmed/c8/C8_24_toutes_les_suites.txt) |

Le volume visible au début de C8_22 venait d'être créé, vide, par un premier démarrage que Docker avait refusé faute de sous-réseau libre. L'installeur vérifie de toute façon que le schéma est vide.

Un essai précédent (`coop-commun-c`) avait échoué à l'étape 26 sur une erreur de ma requête de totaux (`ORA-00937`). Après correction, `reprendre` est reparti de l'étape 26 et a terminé l'installation.

### Première installation complète, sans Neo4j, le 24/12/2026

Projet neuf `coop-commun-b`, Oracle 26ai Free 23.26.4 et MongoDB 8.0. Mêmes contrôles, avec toutes les captures.

| Vérification | Observé | Preuve |
|---|---|---|
| 27 étapes, base neuve | 126 s, toutes réussies | [C8_08](../preuves/ahmed/c8/C8_08_installation_complete.png) |
| Copies : droits, liens, contraintes, contenu | 17 contrôles, 0 écart | [C8_09](../preuves/ahmed/c8/C8_09_copies_et_distribution.png) |
| Vue globale et `COMMANDE` | 369 745 lignes et numéros distincts ; 0 manquante, 0 en trop, 0 mal placée | même trace |
| Accès aux copies | Six comptes métier refusés ; chaque site limité à ses fragments | [C8_10](../preuves/ahmed/c8/C8_10_acces_aux_copies.png) |
| Usage réel | Réservation sur trois sites, groupes impossibles refusés, données identiques après nettoyage | [C8_12](../preuves/ahmed/c8/C8_12_metier_et_copies.png) |
| Panne de Laval | Laval et vue globale en erreur, puis reprise à 0 différence | [C8_11](../preuves/ahmed/c8/C8_11_panne_de_laval.png) |
| MongoDB | Quatre collections, totaux identiques à Oracle ; mesures d'Amine relancées | [C8_13](../preuves/ahmed/c8/C8_13_mongodb_mesures.png), [après redémarrage](../preuves/ahmed/c8/C8_13_mongodb_apres_redemarrage.txt) |
| C1 à C7, A5, A6, puis vérification et relance | Toutes les suites passées | [C8_14](../preuves/ahmed/c8/C8_14_toutes_les_suites.png) |
| Requêtes optimisées d'Amine | 354 rejets ; 109 349 commandes, 0 différence ; index utilisé | [requêtes](../preuves/ahmed/c8/C8_16_requetes_optimisees_amine.txt), [index et secrets](../preuves/ahmed/c8/C8_16_index_et_secrets.txt) |
| Panne d'un shard MongoDB (script d'Amine) | Un tiers des commandes hachées indisponible, 19 782 sur 29 977 en réponse partielle, puis retour complet : mêmes nombres que sa capture | [C8_21](../preuves/ahmed/c8/C8_21_panne_d_un_shard.png) |
| Export du graphe pour Neo4j (script d'Amine) | 22 857 paniers et 340 340 achats conformes. Sa recommandation, recalculée sans Neo4j, donne les cinq mêmes paniers | [trace](../preuves/ahmed/c8/C8_20_export_graphe.txt) |
| Périmètre `coeur`, propriétaire `COOP_A5` | 21 étapes, conforme | [trace](../preuves/ahmed/c8/C8_19_perimetre_coeur.txt) |
| Exports de Yasmine | Trois CSV et 20 472 documents conformes | [trace](../preuves/ahmed/c8/C8_18_exports_yasmine.txt) |

**Arrêt brutal.** Docker s'est arrêté pendant une première série de tests. Après redémarrage, les données étaient intactes, et les objets A5 restés en place ont été retirés par leur propre nettoyage ([trace](../preuves/ahmed/c8/C8_15_nettoyage_a5_apres_arret_docker.txt)). Toutes les suites ont ensuite été rejouées en entier.

### Interactions vérifiées

- **C7 ne suit pas les copies.** La vue matérialisée, les fragments, la vue globale, MongoDB et Neo4j contiennent tous les sites sans filtre. Leur protection est l'absence de droit, contrôlée à chaque vérification.
- **Les commandes groupées ne changent pas.** Elles écrivent dans la base centrale seule. Une commande sur trois sites n'apparaît ni dans les fragments ni dans la vue matérialisée. Elle réussit même quand `SITE_LAVAL` est verrouillé.
- **La vue matérialisée devient « à recompiler »** dès qu'une commande est écrite. C'est normal, mais mes contrôles « aucun objet invalide » échouaient à tort : ils ignorent maintenant cet état, et lui seul.
- **La distribution est simulée** par trois schémas d'une même base. Aucune transaction distribuée n'est démontrée.

### Première installation, le 23/12/2026 (21 étapes, sans L5 à L7)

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

L'installation photographiée précède un seul changement du lanceur : le contrôle des 12 caractères. Le lanceur a ensuite été corrigé pour la reprise (section 4) ; une installation complète et les tests métier ont été refaits avec cette version, sur une base d'essai.

**Différences avec `storage-data`** : les données sont les mêmes (même empreinte). `storage-data` contient C1 à C3, mais ni les rôles C6 ni les politiques C7 dans `COOP`.

## 6. Contributions intégrées

Branches fusionnées dans `feat/Fiabilité&sécurité`, historique et auteurs conservés. Le 26/12/2026 : `main` (`ab32f9b`, PR 83). Le 24/12/2026 : `main` (`f5eda2e`), `Yasmine-Branch` (`5a50b38`), `l6-distribution` (`daa67fd`, qui contient les commits d'Amine de `l5-performance`).

| Livrable | Fichiers | Preuves de l'auteur | Intégration | Reste à confirmer |
|---|---|---|---|---|
| L1, Ruben | Règles, MCD, schéma | CI | Étape 1 | - |
| L2, Yasmine | Chargement, contrôles C1 à C9, dix requêtes | 18 images et la connexion dans `docs/screens` | Étapes 2 à 6 | Requête et résultat sont dans deux images séparées ; le sujet les demande ensemble, avec la connexion |
| L2, exports de Yasmine | Trois CSV par site, un JSON de clients | - | Contenu vérifié, non importé | `commandes_denormalized.json`, cité par le script, n'est pas dans le dépôt. Le JSON contient des courriels |
| L3, A5 et A6 | Fichier à plat, 3NF, vue matérialisée | `docs/preuves/a5`, `a6` | A6 : étape 22. A5 : validée à part | Relecture par Ruben, Yasmine et Amine |
| L4, C1 à C5 | Triggers, package, tests | `docs/preuves/ahmed` | Étapes 7 et 8 | Relecture par un autre membre |
| L5 performance, Amine | Trois requêtes, un index, une vue | Onze captures avant/après | Étapes 21 et 22 | - |
| L5 sécurité, C6 et C7 | Rôles, vues, politiques | `docs/preuves/ahmed` | Étapes 9 à 20 | Profils à valider par l'équipe |
| L6 distribution, Amine | Fragments, liens, panne | Six captures | Étapes 23 à 25 | Pas de texte pour le rapport |
| L6 MongoDB, Amine | Trois clés de sharding comparées, panne d'un shard | Quatre captures | `mongo-charger` | **Clé retenue et justification non écrites ; CAP/PACELC absent** |
| L7 catalogue, Amine | Recherche de paniers dans MongoDB | Une capture | `mongo-charger` | - |
| L7 recommandation, Amine | Graphe Neo4j, chargement, requête | Deux captures | `installer_neo4j.sh` | - |
| L8 | ADR-01, ADR-02 | Citées dans chaque ADR | - | ADR-02 proposé, à relire avec Ruben |
| Rapport, journal, IA | Sections L3, L4, L5 sécurité et C8 en LaTeX ; journaux d'Ahmed | - | - | Autres sections, journaux et déclarations IA des autres membres |

Les cases cochées du README n'ont pas été prises comme preuves : ce tableau vient des fichiers et des essais.

## 7. Récapitulatif C1 à C8

| Tâche | Fichiers | Tests | Captures | Statut | Limites |
|---|---|---|---|---|---|
| C1-C2 | [audit et package](C1_C2_audit_et_commande_groupee.md) | `tests/validation/c1_*`, `c2_*` | `c1/`, `c2/` | Validé 26ai et 11g | L'audit est à suspendre lors d'un rechargement |
| C3 | [capacité](C3_capacite_paniers.md) | `c3_capacite_test.sql` | `c3/` | Validé 26ai et 11g | 31 dépassements historiques conservés ; limite sur `MERGE` |
| C4 | [concurrence](C4_concurrence.md) | `tests/concurrency/` | `c4/` | Validé 26ai et 11g | Attente limitée à 10 s |
| C5 | [annulations](C5_erreurs_et_annulations.md) | `tests/validation/c5/` | `c5/` | Validé 26ai et 11g | Pas de procédure d'annulation métier |
| C6 | [droits](C6_droits_acces.md) | `tests/validation/c6/` | `c6/` | Validé 26ai et 11g | Profils à valider par l'équipe |
| C7 | [sécurité par ligne](C7_securite_par_ligne.md) | `tests/validation/c7/` | `c7/` | Validé 26ai | Indisponible sur 11g XE |
| C8 | ce document | `tests/integration/` | `c8/` | Validé avec Oracle 26ai, MongoDB 8 et Neo4j 5.26 pour `main` au 26/12 | Projet incomplet, voir sections 6 et 10 |

## 8. Limites

- Le lanceur vise l'Oracle 26ai du kit. Sur 11g, C1 à C6 ont été testées séparément, mais C7 n'existe pas : le lanceur refuse cette version.
- L'installation a été exécutée sur un seul ordinateur, sous Windows avec Docker Desktop.
- La reprise suppose qu'un seul installeur est lancé à la fois, et que les sessions de l'installeur interrompu sont terminées.
- Le propriétaire et les administrateurs ne sont pas filtrés par C7.
- Les fragments et la vue matérialisée sont des copies datées. Aucune actualisation n'est programmée, et aucune procédure n'actualise les fragments : le script d'Amine les supprime et les recrée.
- Ni le cluster MongoDB ni Neo4j n'ont d'authentification : usage local seulement. Ils contiennent `id_personne`, un pseudonyme. Dans Neo4j, il est relié aux achats de chacun.
- `id_personne` change à chaque installation : le client de la recommandation n'a donc pas toujours le même numéro, mais les cinq paniers sont les mêmes.
- Le périmètre complet impose le propriétaire `COOP` et la base `FREEPDB1`.

## 9. À transmettre

- **Yasmine.** Les titres `PROMPT` terminés par un tiret, qui masquaient des requêtes, sont corrigés dans la PR 83.
- **Amine.** Q7 cumule maintenant les places (PR 83). `03_q7_avant.sql`, `04_q7_apres.sql` et le passage L5 décrivent l'ancienne requête : les remesurer, ou l'indiquer dans le rapport. `00_mesure_requetes.sql` cherche `MAX(c2.nb_places)`, qui n'existe plus : sa ligne Q7 sera vide.
- **Yasmine.** L'audit des rejets a pris 365 s lors d'un essai, contre 3 s avec un index sur `STG_PANIERS(id_panier)`, à résultats identiques. Le lanceur pose cet index, puis le retire.
- **Ruben.** `TRG_PANIER_GARDE` refuse d'augmenter partiellement la capacité d'un panier déjà sur-réservé. Dans la CI, `COOP_CI` n'a pas `CREATE PROCEDURE` : C1 à C7 n'y sont pas testées.
- **Yasmine.** Refaire une capture par contrôle C1 à C9, avec la requête, le résultat et le nom de la connexion dans la même image.
- **Ruben.** Relire l'ADR-02 et A5. Donner son avis sur la règle du montant et sur la description de `email_source` dans son dictionnaire.
- **Amine.** Livrer le classement CAP/PACELC, la clé de sharding retenue avec sa justification, et le texte L6-L7 du rapport.
- **Amine.** La répartition de `cmd_site` change à chaque chargement : 100/0/0 % sur sa capture, 78/22/0 % puis 54/46/0 % ici. La conclusion tient, car trois sites ne donnent que trois morceaux au plus. Éviter de présenter un pourcentage précis comme stable.
- **Amine.** La commande `mongoimport` n'est écrite nulle part dans ses scripts ; `mongo-charger` la contient maintenant.
- **Tous.** Journal de bord daté et déclaration d'usage de l'IA de chaque membre ; revue croisée.

## 10. Conditions pour clore C8

1. Recevoir d'Amine le classement CAP/PACELC et la justification de la clé de sharding.
2. Fusionner les dernières contributions dans `main`, après revue par un autre membre.
3. Rejouer, depuis cette version de `main` et sur des volumes neufs, l'installation Oracle, MongoDB et Neo4j, puis toutes les suites.
4. Faire relancer l'installation par un autre membre, sur un autre ordinateur.
5. Compiler le rapport complet et vérifier ses renvois.

La condition 4 compte : l'installation n'a été exécutée que sur un seul poste.
