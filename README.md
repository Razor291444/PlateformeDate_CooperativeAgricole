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

- **Membre A — Architecture SQL :** modélisation, normalisation et ADR.
- **Membre B — Ingestion et qualité :** CSV, chargement, C1-C9, documentation et rapport.
- **Membre C — Fiabilité et sécurité :** transactions, triggers, droits SQL et intégration.
- **Membre D — Distribution et performance :** plans, distribution, MongoDB, NoSQL et captures.

Les responsabilités sont des rôles suggérés, pas des silos. Toute modification critique doit être relue par une autre personne.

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