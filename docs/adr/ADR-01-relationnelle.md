# ADR-01 · Adopter Oracle pour le modèle relationnel

**Statut :** accepté — définitif pour le périmètre du projet

**Date :** 23/12/2026

**Remplace :** aucun

## 1. Contexte

Le projet de plateforme de données de la coopérative doit conserver la provenance des quatre CSV, construire un modèle relationnel normalisé et rendre vérifiables les règles d'intégrité avant le chargement des données.
Les fichiers contiennent 4 sites, 20 537 clients, 22 857 paniers et 370 099 commandes, soit 413 497 lignes et 24 508 696 octets (environ 23,4 Mio).
Les relations structurantes sont le rattachement d'un client source à son site d'origine, l'association des clients source à une personne dédupliquée et les commandes reliant un client source à un panier.
Le modèle doit notamment empêcher les clés orphelines, les montants négatifs, les statuts hors domaine, les commandes postérieures au début d'un panier et les réservations qui dépassent sa capacité.
L'audit initial a trouvé 30 montants négatifs, 260 références de commande à un panier absent et 64 dates postérieures au début du panier référencé ; ces anomalies ne doivent pas être corrigées silencieusement ni rendues valides en affaiblissant le schéma.
Le choix porte sur le moteur relationnel de référence pour concevoir, valider et démontrer le projet ; il ne choisit pas à lui seul un fournisseur cloud, une région, une architecture haute disponibilité ou une offre commerciale de production.

### Besoins et invariants couverts

Le modèle relationnel sépare les identifiants importés des entités métier dédupliquées :

- `CLIENT_SOURCE` garde un enregistrement par identifiant de `clients.csv`, son rattachement d'origine et ses attributs bruts.
- `PERSONNE` représente l'identité résolue : les lignes sources ayant le même courriel canonique peuvent pointer vers la même personne ; une adresse absente ne permet aucune fusion.
- `COMMANDE` préserve les identifiants clients et commandes de la source, porte quantité, date, montant et statut, et référence un panier ainsi qu'un groupe facultatif.
- `SITE` et `PANIER` portent leurs identifiants sources ; les groupes multi-sites sont déduits des paniers de leurs commandes plutôt que dupliqués dans une relation supplémentaire.

Les contrôles locaux sont pris en charge par des clés primaires et étrangères, des contraintes `UNIQUE` et `CHECK`. Les invariants qui dépendent d'une autre table ou d'un agrégat sont assurés par des triggers Oracle et par la transaction appelante :

| Règle | Invariant | Implémentation retenue |
|---|---|---|
| R01–R02 | Site identifié, rôle du domaine retenu, identifiant client source et rattachement d'origine conservés. | `PK_SITE`, `CK_SITE_ROLE`, `PK_CLIENT_SOURCE`, `FK_CS_SITE`. |
| R03 | Courriel normalisé unique lorsqu'il est présent ; aucune fusion si le courriel est absent. | `UQ_PERS_EMAIL_NORM`, `CK_PERS_EMAIL_NORM` et résolution idempotente à l'ingestion ; les lignes sources restent séparées. |
| R04–R05 | Un seul site par panier, début renseigné et capacité entière positive. | `FK_PANIER_SITE`, `NN_PANIER_DEBUT`, `CK_PANIER_CAPACITE_POS`. |
| R06 | Toute commande référence un client source et un panier existants. | `FK_CMD_CLIENT`, `FK_CMD_PANIER`. |
| R07–R10 | Montant non négatif, quantité entière positive, statut contrôlé, date au plus égale au début du panier. | `CK_CMD_AMOUNT_NONNEG`, `CK_CMD_QTY_POS`, `CK_CMD_STATUS`, `TRG_CMD_R08`. |
| R11–R12 | Groupe facultatif, groupe multi-sites possible, capacité confirmée respectée et opération groupée annulée en entier au premier échec. | `FK_CMD_GROUPE`, `TRG_CMD_CAPACITE` et transaction atomique pilotée par l'appelant. |

La valeur maximale de quantité observée dans la source (3) n'est pas considérée comme une limite métier. Le plafond de chaque réservation est la capacité disponible du panier, vérifiée au moment de l'écriture.

## 2. Options envisagées

1. **Oracle Database (Oracle Free pour les essais)** — base relationnelle avec contraintes nommées, transactions et triggers pour les règles interlignes ; le DDL du projet y est déjà exécuté et testé.
2. **PostgreSQL** — base relationnelle open source ; les contraintes et fonctions/triggers peuvent exprimer les mêmes invariants, mais le schéma et les preuves devraient être portés et retestés.
3. **MySQL avec InnoDB** — base relationnelle transactionnelle avec clés étrangères ; les contrôles d'agrégat et les opérations groupées demanderaient également des procédures/triggers et une nouvelle campagne de validation.

SQLite n'est pas retenu pour la cible de démonstration : le projet doit démontrer explicitement les règles interlignes concurrentes et l'opération groupée, et le schéma Oracle existe déjà dans l'environnement de travail. Cette exclusion ne signifie pas que SQLite ne peut pas représenter les données relationnelles.

## 3. Critères

### Méthode de comparaison

L'évaluation ci-dessous combine des constats issus des artefacts du projet et des appréciations qualitatives d'architecture. Seuls Oracle et le schéma du projet ont été exécutés. Les autres moteurs n'ont pas été installés, configurés ni benchmarkés dans ce travail ; les mentions de capacités générales ne valent donc pas preuve comparative.

| Critère | Oracle | PostgreSQL | MySQL / InnoDB |
|---|---|---|---|
| **Cohérence** | **Démontrée pour le schéma actuel** : PK, FK, `UNIQUE`, `CHECK`, trois triggers et tests de refus exécutés. Les groupes multi-panier restent atomiques par transaction appelante. | **Capacité attendue élevée**, mais ni portage ni test du modèle dans ce dépôt. Les règles interlignes nécessiteraient leur propre implémentation et des tests de concurrence. | **Capacité attendue élevée pour les références et transactions InnoDB**, mais ni portage ni test du modèle dans ce dépôt. Les règles interlignes nécessiteraient leur propre implémentation et des tests de concurrence. |
| **Disponibilité** | **Non évaluée** : l'essai est une instance locale mono-conteneur, sans réplica ni reprise après panne. Une solution de production reste à concevoir. | **Non évaluée** : réplication, bascule et restauration ne sont pas configurées dans le projet. | **Non évaluée** : réplication, bascule et restauration ne sont pas configurées dans le projet. |
| **Latence et concurrence** | **Fonctionnellement testé, performance inconnue** : les triggers verrouillent les paniers avant le contrôle de capacité ; aucun temps de réponse ou débit n'a été mesuré. | **Non mesurés** : aucune même requête, charge ou configuration comparée. | **Non mesurés** : aucune même requête, charge ou configuration comparée. |
| **Volumétrie** | Les 370 099 commandes sont le volume présent, pas un maximum futur. Le schéma a été créé et testé avec des données synthétiques limitées ; le chargement complet de la source et sa montée en charge ne sont pas encore validés par cet ADR. | Aucune validation sur ce jeu de données. Le volume futur doit être évalué par un chargement et un benchmark comparables. | Aucune validation sur ce jeu de données. Le volume futur doit être évalué par un chargement et un benchmark comparables. |
| **Coût** | Oracle Free a servi aux essais ; le coût de production, les licences éventuelles, l'exploitation et le niveau de service ne sont pas chiffrés. | Le logiciel est open source ; l'infrastructure, l'exploitation, le support et un service managé éventuel restent à budgéter. | Le coût dépend de l'édition, du fournisseur et de l'exploitation ; il n'a pas été estimé pour une cible de production. |
| **Chiffrement en transit** | TLS/TCPS doit être activé et vérifié dans la configuration de déploiement ; l'essai local ne valide pas cette configuration. | TLS doit être activé et vérifié au niveau serveur, client et éventuels intermédiaires. | TLS doit être activé et vérifié au niveau serveur, client et éventuels intermédiaires. |
| **Chiffrement au repos** | À confirmer selon l'édition, le service et le stockage retenus ; Oracle Free testé ne démontre pas à lui seul le chiffrement des fichiers ou sauvegardes. | À traiter au niveau stockage, système ou service managé, puis à vérifier pour les sauvegardes. | À traiter selon l'édition, le stockage ou le service retenu, puis à vérifier pour les sauvegardes. |
| **Adéquation au projet** | **Forte à court terme** : schéma relationnel, scripts, contraintes et preuves sont déjà disponibles et exécutables. | Possible, mais implique une migration des scripts avant de produire les mêmes preuves. | Possible, mais implique une migration des scripts avant de produire les mêmes preuves. |

## 4. Mesures

Les mesures portent sur les données présentes et la validité fonctionnelle du schéma. Elles ne constituent pas une comparaison de débit entre SGBD.

1. **Comptage des sources.** Les quatre CSV ont été parcourus avec Python `csv.DictReader`. Résultats : fermes 4 lignes / 129 octets ; clients 20 537 / 1 641 958 octets ; paniers 22 857 / 1 487 796 octets ; commandes 370 099 / 21 378 813 octets. Total : 413 497 lignes / 24 508 696 octets. Réexécution possible depuis la racine :

   ```python
   import csv
   from pathlib import Path

   for path in sorted(Path("data/raw").glob("*.csv")):
       with path.open(encoding="utf-8-sig", newline="") as source:
           rows = sum(1 for _ in csv.DictReader(source))
       print(path.name, rows, path.stat().st_size)
   ```

2. **Audit qualité pré-modèle.** Vérification des identifiants et références, courriels normalisés, quantités, montants, statuts et cohérence des dates. Résultats consignés dans [`02_modele_relationnel.md`](../modelisation/02_modele_relationnel.md) : 30 montants négatifs, 260 références de panier absentes et 64 commandes datées après le début du panier. Ces cas justifient des rejets documentés, pas des exceptions de schéma.
3. **Création à vide.** Le DDL a été exécuté dans un nouveau schéma Oracle AI Database 26ai Free 23.26.4.0.0 : six tables créées, trois triggers créés, 40 contraintes attendues actives, aucune erreur de compilation et zéro ligne. La preuve reproductible est [`oracle_verify_schema.sql`](../../tests/validation/oracle_verify_schema.sql).
4. **Cas de contrainte.** [`oracle_constraints_test.sql`](../../tests/validation/oracle_constraints_test.sql) accepte des écritures valides, dont une commande de montant nul et plusieurs personnes au courriel absent ; il refuse 17 cas invalides avec le nom de contrainte ou l'erreur métier attendu. Les cas couvrent notamment clés dupliquées, FK invalides, domaines, date, quantité fractionnaire, capacité, identité et mises à jour de panier.
5. **Atomicité du groupe.** Le test insère d'abord une commande puis fait échouer la suivante par surcapacité sur un autre panier. Après `ROLLBACK TO SAVEPOINT`, aucune des deux lignes du groupe n'est présente ; le test complet finit par `ROLLBACK` et le contrôle de schéma confirme de nouveau zéro ligne.
6. **Limites de la preuve.** Le conteneur Oracle de validation est éphémère et mono-instance. Le volume intégral des CSV n'a pas été chargé pour cette validation, aucune latence, mesure p95, charge concurrente soutenue, bascule, restauration ni comparaison identique des trois moteurs n'est disponible.

Les mêmes scripts sont exécutés dans le workflow [ci-oracle.yml](../../.github/workflows/ci-oracle.yml), sur push, pull request ou lancement manuel. Cette CI vérifie les scripts et invariants, mais n'est ni un benchmark ni une preuve de sécurité de production.

## 5. Décision

Nous choisissons et confirmons **Oracle comme SGBD relationnel de référence pour le périmètre du projet** : son schéma vierge, ses 40 contraintes et ses trois triggers ont été créés et vérifiés, et les cas synthétiques d'acceptation/refus passent.
Le statut définitif concerne l'architecture et les livrables relationnels de ce projet ; il ne signifie pas que la plateforme de production, le coût, la sécurité opérationnelle ou les performances sont déjà validés.

### Décisions d'implémentation associées

- Conserver comme PK les identifiants sources `id_site`, `id_client_source`, `id_panier`, `id_commande` et `id_groupe`, car les CSV fournissent ces identifiants et les relations métier les référencent. `id_personne` est technique et généré.
- Distinguer identité source et personne dédupliquée : une même adresse normalisée peut relier plusieurs clients sources à une personne ; une adresse absente crée une personne distincte pour chaque ligne.
- Garder la commande liée au client source d'origine, pas directement à la personne : cette décision conserve la traçabilité de chaque commande.
- Utiliser `NUMBER(12,2)` pour les montants ; les montants négatifs de source sont des rejets/anomalies et ne doivent pas être transformés en montants acceptés.
- Représenter les statuts valides par `CONFIRMEE` et `ANNULEE`. Seules les commandes confirmées consomment la capacité.
- Traiter R08 et R12 comme des règles interlignes : trigger pour la cohérence avec le panier et vérification de capacité sous verrou. Une réservation groupée multi-panier exige une transaction unique ; le code appelant préverrouille les paniers dans l'ordre croissant et annule l'ensemble en cas d'échec.
- Ne pas créer de faits de parrainage : la relation réflexive facultative existe dans le modèle, mais reste `NULL` tant qu'une source légitime ne fournit pas cette information.

## 6. Conséquences et risques

### Bénéfices

- Les clés et domaines sont vérifiés par la base, près des écritures ; les identifiants sources et la provenance ne dépendent pas uniquement de conventions dans les scripts d'import.
- Les noms de contraintes donnent des erreurs attribuables aux règles, et les scripts de validation peuvent recréer le schéma sans dépendre de données préexistantes.
- Le modèle normalisé réduit la duplication des sites, paniers et personnes ; les commandes restent attachées aux identifiants source nécessaires à l'audit.
- Les scripts SQL, tests et CI offrent un point de départ reproductible pour le chargement, l'intégration et les travaux ultérieurs de concurrence.

### Coûts, limites et parades

- **Dépendance Oracle :** les types, triggers PL/SQL, gestion d'identité et commandes SQL*Plus sont spécifiques au moteur. Une migration demanderait un portage et la réexécution des tests, pas seulement la conversion des types.
- **État de production inconnu :** sauvegarde/restauration, réplication, supervision, patching, haute disponibilité, coût et objectifs RPO/RTO ne sont pas couverts par le schéma local ; ils devront être définis avant toute mise en service réelle.
- **Contention de capacité :** les commandes simultanées d'un même panier se sérialisent sur le verrou de ligne panier. Cela protège l'invariant mais peut augmenter la latence sous contention ; surveiller l'attente de verrous et répartir les périodes/sites si nécessaire sans retirer le contrôle.
- **Réservations multi-panier :** des transactions concurrentes verrouillant les paniers dans des ordres différents peuvent créer des interblocages. La parade est de prendre les verrous dans l'ordre croissant des identifiants, garder les transactions courtes et annuler/rejouer proprement en cas d'interblocage.
- **Résolution d'identité :** l'unicité de `courriel_normalise` empêche les doublons dans `PERSONNE`, mais ne rattache pas automatiquement les clients à la bonne personne. L'ingestion doit réaliser une recherche/réutilisation transactionnelle, traiter les courriels absents comme non fusionnables et journaliser le mapping sans altérer la source.
- **Qualité source :** le DDL strict refuse les lignes anormales relevées. Un pipeline de staging, de motifs de rejet et de correction traçable est nécessaire pour éviter la perte silencieuse d'enregistrements.
- **Sécurité incomplète à ce stade :** l'existence de colonnes et contraintes ne fournit ni contrôle d'accès applicatif, ni chiffrement vérifié, ni durée de conservation. Ces mesures relèvent de la configuration et de l'exploitation à venir.

### Seuil de réexamen

Les seuils ci-dessous sont des **seuils de gouvernance proposés**, pas des performances mesurées ni des limites Oracle :

1. Réouvrir cet ADR avant d'atteindre **1 000 000 de commandes** ou si la volumétrie annuelle projetée dépasse la capacité de stockage et de sauvegarde budgétée.
2. Réouvrir si une campagne reproductible observe une **latence p95 supérieure à 500 ms** pour une requête métier critique à **50 sessions concurrentes**, après indexation raisonnable et sur un environnement représentatif.
3. Réouvrir si le coût total Oracle chiffré (licences éventuelles, service, stockage, sauvegardes, exploitation) dépasse le budget approuvé ou si les objectifs de disponibilité et de reprise ne peuvent pas être satisfaits.
4. En cas de réexamen, charger le même instantané de données assaini, exécuter les mêmes requêtes et scénarios de concurrence sur Oracle, PostgreSQL et MySQL, mesurer latence p50/p95/p99, débit, verrous, taille disque et coût, puis comparer la restauration et les contrôles de sécurité.

Une évolution des règles métier, l'ajout d'autres systèmes sources ou un besoin de résidence/localisation qui n'est pas satisfait déclenche également une revue, même si les seuils de volume et de latence ne sont pas atteints.

## 7. Volet RGPD

### Données et finalités

Le périmètre contient des données relatives à des personnes : identifiants clients source, noms, prénoms, courriels brut et normalisé, téléphone, ville, date d'inscription, rattachement au site et historique de commandes. Les identifiants techniques restent des données pseudonymisées lorsqu'ils sont reliables à une personne ; ils ne sont pas anonymes par défaut.
Les finalités prévues sont la gestion des clients et des commandes, le contrôle des réservations, la qualité des données et des analyses agrégées. Le champ de parrainage est facultatif, n'est pas rempli à partir d'une supposition et n'est collecté que si une finalité réelle et une base légale sont établies.

### Minimisation et accès

- Collecter uniquement les attributs nécessaires à ces finalités ; toute donnée non utilisée (par exemple un téléphone si le processus n'en a pas besoin) doit être réévaluée avant le chargement opérationnel.
- Séparer les rôles : l'équipe de gestion des commandes accède aux données nécessaires à leur exécution ; les analystes utilisent des vues et exports pseudonymisés sans courriel, téléphone ni nom lorsque ces attributs ne sont pas requis.
- Réserver l'accès aux données brutes et aux fichiers rejetés aux personnes chargées de l'ingestion/qualité, avec journalisation des accès selon les capacités de la plateforme.
- La CI utilise seulement des données synthétiques. Ne pas copier les CSV sources dans les logs de build, tickets publics, artefacts CI ou captures partagées.

### Conservation, effacement et copies

- Les durées précises ne sont pas déduites des fichiers ni fixées par cet ADR : le responsable de traitement doit les valider selon la finalité et les obligations applicables avant la production.
- Formaliser un calendrier distinct pour les profils actifs, les commandes soumises à conservation légale, les fichiers `raw`, les rejets, les exports de travail et les journaux ; automatiser une purge ou anonymisation périodique une fois les règles validées.
- Lorsqu'une suppression ou rectification est applicable, identifier les commandes et références via `CLIENT_SOURCE` puis exécuter une procédure contrôlée qui respecte les obligations de conservation et préserve seulement les données légalement nécessaires.
- Propager l'effacement ou la rectification à la base primaire, aux répliques, caches, exports et fichiers dérivés. Les sauvegardes doivent avoir une rétention documentée et des accès restreints ; si elles ne sont pas modifiables ligne à ligne, réappliquer les effacements après restauration avant de rendre le service accessible.
- Définir les politiques de conservation et purge avant la mise en production ; aucun TTL ou délai chiffré n'est affirmé tant que ces durées ne sont pas validées.

### Localisation et sécurité

La région et le fournisseur de production ne sont pas choisis par cet ADR. Privilégier un hébergement dans l'UE ; tout transfert hors UE doit être examiné et encadré par les garanties juridiques applicables avant d'être activé. Vérifier également la localisation des sauvegardes, journaux de diagnostic et services de support.
Exiger TLS/TCPS pour les connexions client-serveur et vérifier la configuration effective. Chiffrer au repos les fichiers de base et sauvegardes via le mécanisme de l'offre retenue ; gérer les clés séparément avec accès restreint et rotation documentée. La validation Oracle Free locale ne prouve ni le chiffrement, ni la résidence, ni la conformité du futur service.

Ce volet constitue une décision d'architecture et une liste de contrôles à réaliser ; il ne remplace ni l'analyse de base légale, ni la détermination des durées applicables, ni une revue par le responsable de traitement ou le DPO.

## 8. Liens

Modèle : [`01_mcd.puml`](../modelisation/01_mcd.puml), [`02_modele_relationnel.md`](../modelisation/02_modele_relationnel.md), [`03_dictionnaire_donnees.md`](../modelisation/03_dictionnaire_donnees.md) ; DDL : [`01_schema_oracle.sql`](../../sql/01_schema/01_schema_oracle.sql) ; preuves : [`oracle_verify_schema.sql`](../../tests/validation/oracle_verify_schema.sql), [`oracle_constraints_test.sql`](../../tests/validation/oracle_constraints_test.sql), [`ci-oracle.yml`](../../.github/workflows/ci-oracle.yml).
