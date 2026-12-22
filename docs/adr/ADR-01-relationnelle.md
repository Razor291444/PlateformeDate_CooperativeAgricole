# ADR-01 · Adopter Oracle pour le modèle relationnel

**Statut :** proposé — 22/12/2026

## 1. Contexte

Le projet doit préserver les identifiants source, contrôler les références entre clients, paniers et commandes, et faire respecter les règles interlignes de date et de capacité.
Les CSV représentent 4 sites, 20 537 clients, 22 857 paniers et 370 099 commandes, soit 413 497 lignes et environ 23,4 Mio.
L'audit relève aussi 30 montants négatifs, 260 références vers un panier absent et 64 dates postérieures au début du panier ; ces lignes doivent être rejetées ou corrigées explicitement.
Le modèle sépare `CLIENT_SOURCE` de `PERSONNE`, conserve `COMMANDE` comme association porteuse et normalise les données jusqu'à la 3NF.
Oracle a été choisi comme cible relationnelle du projet ; son DDL, ses contraintes nommées et ses triggers ont déjà été exécutés sur une base vierge.
L'enjeu de cet ADR est de confirmer cette cible de projet sans prétendre qu'une comparaison de performances entre moteurs a été réalisée.

## 2. Options envisagées

1. **Oracle Database (Oracle Free pour les essais)** — modèle relationnel normalisé, contraintes SQL nommées et triggers pour les règles interlignes.
2. **PostgreSQL** — base relationnelle open source, contraintes et fonctions/triggers pour les mêmes invariants.
3. **MySQL avec InnoDB** — base relationnelle transactionnelle, clés étrangères et triggers pour les contraintes métier.

## 3. Critères

Appréciation qualitative pour les versions et configurations envisagées ; les latences ne sont pas benchmarkées. « Élevé » indique une capacité ou un effort favorable pour ce projet, et non une mesure de débit.

| Option | Cohérence | Disponibilité | Latence | Volumétrie | Coût | Sécurité : transit et repos |
|---|---|---|---|---|---|---|
| Oracle | Très forte : PK/FK/UNIQUE/CHECK et triggers utilisés dans le schéma validé. | Moyenne dans l'environnement de test mono-instance ; haute disponibilité à concevoir pour la production. | Non mesurée. | Adaptée aux 370 099 commandes actuelles ; capacité future non benchmarkée. | Faible pour les essais avec Oracle Free ; coût de production à chiffrer selon l'offre et les licences. | TLS/TCPS à configurer en transit ; chiffrement au repos à vérifier selon l'édition ou le service retenu. |
| PostgreSQL | Très forte : contraintes relationnelles, transactions et triggers disponibles. | Configurable par réplication et service managé ; aucune configuration testée ici. | Non mesurée. | Adaptée au volume du projet ; capacité future non benchmarkée. | Faible avec une installation open source ; exploitation et service managé restent à budgéter. | TLS disponible ; chiffrement au repos via stockage ou solution d'exploitation à configurer. |
| MySQL / InnoDB | Forte : transactions et contraintes référentielles ; les règles interlignes demandent des triggers/procédures adaptés. | Configurable par réplication ou service managé ; aucune configuration testée ici. | Non mesurée. | Adaptée au volume du projet ; capacité future non benchmarkée. | Faible à modéré selon édition et service choisi ; exploitation à budgéter. | TLS disponible ; chiffrement au repos à configurer selon édition et infrastructure. |

## 4. Mesures

- Parcours des quatre CSV avec `csv.DictReader` (annexe : [`data/raw/`](../../data/raw/)) : 413 497 lignes au total ; détail des volumes et anomalies dans [`02_modele_relationnel.md`](../modelisation/02_modele_relationnel.md).
- Création sur un schéma vierge Oracle AI Database 26ai Free 23.26.4.0.0 : six tables, 40 contraintes actives et trois triggers valides ; contrôle à zéro ligne après création (preuve : [`oracle_verify_schema.sql`](../../tests/validation/oracle_verify_schema.sql)).
- Tests des contraintes : deux cas valides et 17 cas invalides refusés comme attendu, dont la surcapacité, la date incohérente et le rollback d'une réservation groupée (preuve : [`oracle_constraints_test.sql`](../../tests/validation/oracle_constraints_test.sql)).
- Ces résultats valident le schéma et ses invariants, pas les performances. Aucun temps de réponse comparatif, test de concurrence représentatif ni essai de reprise après panne n'est disponible à la date de cet ADR.

## 5. Décision

Nous choisissons **Oracle** comme cible relationnelle du projet parce que le modèle et les règles imposées y sont déjà implémentés et validés sur un schéma vierge. Ce choix confirme la cible de développement ; il ne constitue pas encore une approbation de plateforme de production ni une conclusion de performance.

## 6. Conséquences et risques

Les clés, contraintes nommées et triggers Oracle fournissent un schéma reproductible et permettent de rejeter les données incohérentes au lieu de les masquer.
Les tests et outils deviennent spécifiques à Oracle ; une migration vers PostgreSQL ou MySQL nécessiterait de réécrire et revalider les triggers et les scripts.
Oracle Free suffit aux essais, mais le coût, le niveau de service, la sauvegarde et la haute disponibilité de la cible de production restent à chiffrer.
Le trigger de capacité verrouille les paniers ; une réservation multi-panier doit les verrouiller par identifiant croissant et annuler toute la transaction au premier échec.
La latence et la montée en charge ne sont pas établies : un benchmark représentatif et des mesures de concurrence restent à produire avant la mise en production.
**Seuil de réexamen proposé, non mesuré :** rouvrir cet ADR si le volume dépasse 1 000 000 de commandes, si la latence p95 dépasse 500 ms à 50 sessions concurrentes sur les requêtes métier retenues, ou si le coût Oracle dépasse le budget validé ; comparer alors Oracle, PostgreSQL et MySQL sur le même jeu de données et les mêmes scénarios.

## 7. Volet RGPD

Les données personnelles comprennent les identifiants clients source, nom, prénom, courriel brut et normalisé, téléphone, ville, date d'inscription et le lien entre un client et ses commandes.
L'accès doit suivre le moindre privilège : l'équipe opérationnelle accède aux champs nécessaires au service ; les analystes utilisent des identifiants pseudonymisés et des exports sans coordonnées directes.
La durée proposée est celle de la relation active, complétée uniquement par les durées légales applicables aux pièces de commande ; les durées exactes doivent être validées par le responsable compétent avant production, sans les déduire du jeu de données.
Une purge périodique doit supprimer ou anonymiser les profils devenus éligibles, après vérification des obligations de conservation ; les CSV bruts et fichiers de rejet doivent avoir une durée et des accès distincts.
Toute suppression doit couvrir la base primaire, les répliques et les exports ; les sauvegardes doivent être à accès restreint et expirer selon une politique documentée, avec réapplication de la purge après restauration si nécessaire.
Les données de test CI sont synthétiques ; les CSV contenant des données personnelles ne doivent pas être injectés dans CI.
La région d'hébergement n'est pas encore choisie : privilégier une localisation dans l'UE et ne permettre aucun transfert hors UE sans examen préalable du cadre juridique et des garanties applicables.
Le chiffrement en transit (TLS/TCPS) et au repos (chiffrement de stockage ou TDE selon l'offre) est une exigence de déploiement à confirmer ; Oracle Free utilisé pour la validation ne démontre pas à lui seul ces contrôles de production.

## 8. Liens

Modèle : [`01_mcd.puml`](../modelisation/01_mcd.puml), [`02_modele_relationnel.md`](../modelisation/02_modele_relationnel.md), [`03_dictionnaire_donnees.md`](../modelisation/03_dictionnaire_donnees.md) ; implémentation et preuves : [`01_schema_oracle.sql`](../../sql/01_schema/01_schema_oracle.sql), [`oracle_verify_schema.sql`](../../tests/validation/oracle_verify_schema.sql), [`oracle_constraints_test.sql`](../../tests/validation/oracle_constraints_test.sql).
