# Arborescence du dépôt

Ce dépôt organise le projet de plateforme de données de la coopérative agricole. Les dossiers séparent les sources, la documentation, les implémentations SQL/NoSQL, les tests et les outils d'exécution.

```text
/
├── README.md
├── .github/
│   ├── ISSUE_TEMPLATE/
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── workflows/
│       └── ci-oracle.yml
├── data/
│   ├── raw/
│   │   ├── fermes.csv
│   │   ├── clients.csv
│   │   ├── paniers.csv
│   │   └── commandes.csv
│   ├── processed/
│   └── rejected/
├── docs/
│   ├── architecture/
│   │   └── arborescence.md
│   ├── adr/
│   │   └── ADR-01-relationnelle.md
│   ├── journal/
│   │   ├── journal_de_bord.md
│   │   └── declaration_utilisation_IA.md
│   ├── modelisation/
│   │   ├── 01_mcd.puml
│   │   ├── 02_modele_relationnel.md
│   │   └── MCD.png
│   └── rapport/
├── nosql/
│   ├── mongodb/
│   └── other_engines/
├── scripts/
├── sql/
│   ├── 01_schema/
│   │   └── 01_schema_oracle.sql
│   ├── 02_constraints/
│   ├── 03_loading/
│   ├── 04_queries/
│   ├── 05_normalization/
│   ├── 06_transactions/
│   ├── 07_performance/
│   ├── 08_security/
│   └── 09_distribution/
└── tests/
    ├── integration/
    ├── concurrency/
    ├── performance/
    └── validation/
        ├── oracle_verify_schema.sql
        └── oracle_constraints_test.sql
```

## Rôle des dossiers

### Documentation — `docs/`

- `architecture/` décrit l'organisation du dépôt et les décisions de structure.
- `modelisation/` contient le MCD, son export graphique et le modèle relationnel avec la normalisation.
- `adr/` accueille les décisions d'architecture et leurs justifications.
- `journal/` conserve le suivi des travaux et les décisions prises pendant le projet.
- `rapport/` rassemble les éléments destinés au rapport final.

Les fichiers de modélisation actuels sont [`01_mcd.puml`](../modelisation/01_mcd.puml), [`02_modele_relationnel.md`](../modelisation/02_modele_relationnel.md) et [`MCD.png`](../modelisation/MCD.png).

### Données — `data/`

- `raw/` contient les CSV sources. Ils sont la référence factuelle et ne doivent pas être modifiés silencieusement.
- `processed/` est destiné aux données nettoyées et transformées de façon reproductible.
- `rejected/` conserve les lignes écartées avec leur motif de rejet, afin de rendre les contrôles auditables.

### SQL — `sql/`

Les dossiers numérotés séparent les étapes de l'architecture SQL et indiquent leur ordre logique :

| Dossier | Contenu prévu |
|---|---|
| `01_schema/` | Création des tables et du schéma relationnel. |
| `02_constraints/` | Contraintes et règles d'intégrité complémentaires. |
| `03_loading/` | Chargement des données et transformations. |
| `04_queries/` | Requêtes métier. |
| `05_normalization/` | Dépendances fonctionnelles et exercices de normalisation. |
| `06_transactions/` | Transactions, concurrence et opérations groupées. |
| `07_performance/` | Indexation, plans d'exécution et mesures d'optimisation. |
| `08_security/` | Rôles, privilèges et protections. |
| `09_distribution/` | Distribution des données et scénarios de reprise. |

Le schéma Oracle actuel se trouve dans [`01_schema_oracle.sql`](../../sql/01_schema/01_schema_oracle.sql).

### Tests — `tests/`

- `validation/` vérifie les contraintes et la qualité des données.
- `integration/` vérifie le fonctionnement des composants ensemble.
- `concurrency/` accueille les scénarios multi-sessions.
- `performance/` contient les mesures et comparaisons de performance.

Les scripts [`oracle_verify_schema.sql`](../../tests/validation/oracle_verify_schema.sql) et [`oracle_constraints_test.sql`](../../tests/validation/oracle_constraints_test.sql) vérifient le schéma Oracle et ses contraintes.

### NoSQL — `nosql/`

- `mongodb/` rassemble le modèle, les scripts de chargement et les requêtes MongoDB.
- `other_engines/` accueille les expérimentations avec les autres moteurs NoSQL retenus.

### Automatisation et outils

- `scripts/` contient les outils reproductibles qui ne sont pas spécifiques à un moteur SQL ou NoSQL.
- `.github/ISSUE_TEMPLATE/` et `.github/PULL_REQUEST_TEMPLATE.md` structurent les contributions.
- `.github/workflows/ci-oracle.yml` démarre Oracle Free sur push, pull request ou lancement manuel ; le workflow crée un schéma vierge, exécute le DDL, vérifie les contraintes et lance les cas d'acceptation/refus.
- `README.md` présente le projet, son organisation générale et ses livrables.

Certains dossiers sont encore des emplacements prévus pour les étapes suivantes du projet. Les fichiers `.gitkeep` servent uniquement à conserver ces dossiers vides dans Git ; ils ne représentent pas des données ni des scripts applicatifs.
