# Plateforme de données — Coopérative agricole

Projet universitaire **Data Storage Systems (SQL & NoSQL)** du Groupe 10.

Objectif : concevoir une plateforme reproductible couvrant la modélisation relationnelle, le chargement des données, les contrôles C1-C9, la fiabilité, la performance, la sécurité, la distribution, deux moteurs NoSQL et les décisions architecturales.

## Dépôt

- Données brutes : `data/raw/{fermes,clients,paniers,commandes}.csv`
- Organisation cible : `docs/`, `sql/`, `nosql/`, `tests/`, `scripts/`
- Roadmap GitHub : [Issues](../../issues) · [Milestones](../../milestones)

Les fichiers CSV présents sont la seule source factuelle de données. Ne jamais modifier les fichiers de `data/raw/` silencieusement.

## Roadmap

| Phase | Jalons | Échéance | Résultat attendu |
|---|---|---|---|
| M0 | Initialisation et reconnaissance | 17/12/2026 | Inventaire vérifié du dépôt, des données, du kit et des outils |
| M1 | Modélisation relationnelle | 18/12/2026 | Règles, ER, schéma relationnel et scripts SQL testés |
| M2 | Chargement et requêtes métier | 19/12/2026 | Chargement reproductible, C1-C9 et dix requêtes métier |
| M3 | Normalisation | 19/12/2026 | Dépendances, décomposition 3NF/BCNF et dénormalisation mesurée |
| M4 | Transactions et concurrence | 20/12/2026 | Triggers, opération groupée atomique et démonstration à deux sessions |
| M5 | Performance et sécurité | 21/12/2026 | Trois optimisations, droits SQL et mécanisme de sécurité |
| M6 | Distribution et MongoDB | 22/12/2026 | Fragments, liens, vues globales, panne/reprise et shard |
| M7 | NoSQL et ADR | 23/12/2026 | Deux moteurs confirmés et deux ADR avec volet RGPD |
| M8 | Intégration et rendu | 26/12/2026 | Validation sur installation neuve, rapport et preuves finales |

Le 24 décembre est réservé à l’intégration, le 25 au rapport et aux preuves, et le 26 à la vérification finale.

## Organisation proposée

### Membre A — Ruben : Architecture SQL

Responsable de la modélisation, de la normalisation et de la coordination
des deux ADR. Livrables : **L1, L3 et coordination de L8**.

- [✅] **22/12 — A1 :** Formaliser au moins 12 règles de gestion numérotées et vérifiables.
- [✅] **22/12 — A2 :** Réaliser le modèle conceptuel avec les entités, associations, cardinalités et relations particulières imposées.
- [✅] **23/12 — A3 :** Produire le modèle relationnel et le dictionnaire des données, avec la correspondance entre clients sources et personnes distinctes.
- [✅] **23/12 — A4 :** Écrire le DDL et les contraintes nommées ; vérifier leur création sur une base vide.
- [✅] **24/12 — A5 :** Construire le fichier à plat avec Yasmine et documenter les dépendances ainsi que la décomposition en 3NF ou BCNF. → [Normalisation démontrée](docs/modelisation/05_normalisation_demontree.md)
- [✅] **26/12 — A6 :** Proposer une dénormalisation et documenter avec Amine le gain mesuré et le coût de maintenance. → [Dénormalisation mesurée](docs/modelisation/04_denormalisation_mesuree.md)
- [✅] **26/12 — A7 :** Finaliser les deux ADR : commandes groupées avec Ahmed ; distribution ou NoSQL avec Amine.
- [ ] **26/12 :** Fournir sa partie du rapport, ses schémas et ses preuves.

### Membre B — Yasmine : Ingestion et qualité

Responsable des CSV, du chargement, des contrôles C1 à C9 et de
l’assemblage du rapport. Livrable principal : **L2**.

- [✅] **22/12 — B1 :** Examiner les quatre CSV : colonnes, volumes, formats, valeurs manquantes et doublons.
- [✅] **22/12 — B2 :** Produire l’audit des anomalies : références inexistantes, montants négatifs, dates incohérentes et doublons de personnes.
- [✅] **24/12 — B3 :** Réaliser le chargement reproductible en staging, puis les transformations.
- [✅] **24/12 — B4 :** Conserver les rejets, leurs motifs, les corrections, les correspondances d’identifiants et le journal de chargement.
- [✅] **25/12 — B5 :** Vérifier les neuf contrôles C1 à C9 et fournir les valeurs obtenues avec neuf captures.
- [✅] **25/12 — B6 :** Produire les dix requêtes métier avec les techniques imposées, leurs résultats et leurs interprétations.
- [✅] **24/12 :** Préparer avec Amine les exports nécessaires aux moteurs NoSQL.
- [✅ ] **27/12 — B7 :** Finaliser la procédure d’import et assembler les contributions dans un rapport homogène.

### Membre C — Ahmed : Fiabilité et sécurité

Responsable des transactions, des triggers, des droits SQL et de
l’intégration. Livrables : **L4 et sécurité de L5**.

Installer tout le projet sur une base neuve : [docker/integration](docker/integration/README.md).

- [✅] **24/12 — C1 :** Créer au moins deux triggers, dont un journal d’audit, et préparer leurs démonstrations.
- [✅] **25/12 — C2 :** Développer le package et la procédure de commande groupée multi-sites, avec acceptation ou annulation complète.
- [✅] **25/12 — C3 :** Empêcher les nouvelles sur-réservations et démontrer un cas accepté et un dépassement refusé.
- [✅] **26/12 — C4 :** Reproduire une anomalie avec deux sessions, appliquer une correction et fournir les preuves avant/après.
- [✅] **26/12 — C5 :** Tester les erreurs et annulations ; vérifier l’absence de réservation partielle.
- [✅] **25/12 — C6 :** Créer les rôles, privilèges et vues de restriction ; fournir la matrice des droits.
- [✅] **26/12 — C7 :** Implémenter la protection supplémentaire prévue par le kit et démontrer les accès autorisés et refusés.
- [✅] **26/12 :** Contribuer à l’ADR sur les commandes groupées et fournir sa partie du rapport avec ses preuves.
- [ ] **27/12 — C8 :** Finaliser l’ordre d’exécution et coordonner une installation complète sur un kit neuf.

### Membre D — Amine : Distribution et performance

Responsable des plans d’exécution, de la distribution, de MongoDB et
des usages NoSQL. Livrables : **performance de L5, L6 et L7**.

- [x] **25/12 — D1 :** Sélectionner trois requêtes lentes avec Yasmine ; enregistrer les plans et les blocs lus avant optimisation.
- [x] **26/12 — D2 :** Tester les optimisations avec Ahmed et comparer les mesures avant/après à résultats identiques.
- [x] **26/12 — D3 :** Mettre en place une vue matérialisée ou un partitionnement et justifier le choix par une mesure.
- [x] **24/12 — D4 :** Définir avec Ruben les fragments par site, les liens et les vues globales ; vérifier la reconstruction.
- [x] **26/12 — D5 :** Simuler la panne d’un site et sa restauration ; vérifier les données après reprise.
- [x] **26/12 — D6 :** Créer une collection MongoDB shardée, comparer les clés candidates et justifier la clé retenue.
- [x] **26/12 — D7 :** Réaliser deux usages métier sur les moteurs NoSQL du kit : modèles, chargements, requêtes et résultats.
- [x] **26/12 — D8 :** Expliquer les compromis CAP/PACELC de la configuration testée et contribuer à l’ADR distribution ou NoSQL.
- [x] **26/12 :** Fournir sa partie du rapport et les captures de ses expériences.




## Règle de travail commune

Une issue n’est terminée que lorsque :

1. Le code ou la documentation est poussé sur GitHub.
2. Les tests sont exécutés et leur résultat observé est enregistré.
3. Les preuves sont conservées dans le dépôt ou les annexes.
4. Un membre différent du développeur principal réalise la revue.

## Livrables obligatoires

- L1 modélisation, L2 chargement/requêtes, L3 normalisation.
- L4 transactions/concurrence, L5 performance/sécurité.
- L6 distribution/MongoDB, L7 NoSQL, L8 ADR.
- Neuf valeurs C1-C9, journal de bord et déclaration d’utilisation de l’IA.
- Rapport final inférieur à 12 pages hors annexes.
