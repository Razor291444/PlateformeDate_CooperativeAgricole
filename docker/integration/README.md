# integration : installer tout le projet dans une base neuve

Une base Oracle 26ai vide et, si on le demande, un cluster MongoDB shardé et une base Neo4j vides. Mêmes images que le kit, mais ports (Oracle 11621, MongoDB 37117, Neo4j 17574 et 17787), volumes et mots de passe distincts. Rien n'est partagé avec `docker/storage-data` ni avec le kit. Détails, ordre et limites : [C8, installation intégrée](../../docs/fiabilite/C8_installation_integree.md).

Commandes PowerShell, à lancer depuis `docker/integration`.

**1. Créer les mots de passe locaux** (tirés au hasard, écrits dans `.env`, jamais affichés). Si `.env` existe déjà, seules les variables absentes y sont ajoutées, comme les trois `MDP_SITE_…` de la distribution :

```powershell
powershell -ExecutionPolicy Bypass -File .\preparer_env.ps1
```

**2. Démarrer la base** (environ une minute la première fois, 4 Go de mémoire au plus) :

```powershell
docker compose up -d --wait oracle
```

**3. Installer Oracle** : 27 étapes, environ deux minutes. Aucune démonstration ni panne n'est lancée :

```powershell
docker compose exec oracle bash /projet/scripts/installation/installer.sh installer
```

**4. Installer MongoDB** (environ deux minutes, 4 Go de mémoire au plus). L'étape 3 a préparé les fichiers :

```powershell
docker compose --profile mongodb up -d configsvr1 shard1a shard2a shard3a mongos
```

```powershell
docker compose run --rm mongo-init
```

```powershell
docker compose run --rm mongo-charger
```

`mongo-charger` refuse une base `coop` déjà remplie : le script d'Amine commence par supprimer ses collections. Le cluster n'a pas d'authentification, comme celui du kit : usage local seulement. Au premier démarrage, `mongos` reste signalé en mauvaise santé tant que `mongo-init` n'a pas été lancé : c'est normal.

**5. Installer Neo4j** (moins d'une minute, 2 Go de mémoire au plus). Le chargement refuse une base qui contient déjà des nœuds :

```powershell
docker compose --profile neo4j up -d --wait neo4j
```

```powershell
docker compose exec neo4j bash /projet/scripts/installation/installer_neo4j.sh
```

Neo4j n'a pas de mot de passe, comme dans la configuration d'Amine : usage local seulement. Interface : `http://localhost:17574`.

| Autre action | Commande (après `docker compose exec oracle bash /projet/`) |
|---|---|
| Contrôler les prérequis, sans rien modifier | `scripts/installation/installer.sh prerequis` |
| Continuer après un échec ou une interruption, si c'est sûr | `scripts/installation/installer.sh reprendre` |
| Voir les étapes | `scripts/installation/installer.sh etat` |
| Contrôler une installation terminée | `scripts/installation/installer.sh verifier` |
| Tester avec les comptes métier | `tests/integration/executer_c8.sh metier` |
| Vérifier qui peut lire les copies | `tests/integration/executer_integration.sh acces` |
| Vérifier que l'index est utilisé | `tests/integration/executer_integration.sh index` |
| Chercher les mots de passe dans les textes SQL et les journaux | `tests/integration/executer_integration.sh secrets` |
| **Démonstration** : panne de Laval, base d'essai seulement | `tests/integration/executer_integration.sh panne` |

Mesures MongoDB, comparées à Oracle :

```powershell
docker compose exec mongos bash /projet/tests/integration/executer_mongodb.sh
```

Graphe et recommandation Neo4j, comparés à Oracle :

```powershell
docker compose exec neo4j bash /projet/tests/integration/executer_neo4j.sh
```

**Périmètre.** Avec le propriétaire `COOP`, l'installation est complète. Avec un autre propriétaire, par exemple `COOP_A5` pour les essais A5 et A6, elle s'arrête au périmètre `coeur`, sans index, vue matérialisée ni distribution : les scripts d'Amine nomment `COOP` et `FREEPDB1`. Pour demander `coeur` avec `COOP` : `$env:PERIMETRE = 'coeur'`.

**Vérifier après usage.** `verifier` compare aussi les fragments et la vue matérialisée à la base centrale. Après de vraies commandes, un écart y est normal : rien ne met ces copies à jour automatiquement.

Un journal par étape est écrit dans `docker/integration/journal/` (ou `JOURNAL_LOCAL`), ignoré par Git. Les exports pour MongoDB et Neo4j sont dans `echanges/` (ou `ECHANGES_LOCAL`), ignoré aussi.

**Arrêter** en gardant les données, puis redémarrer avec l'étape 2 :

```powershell
docker compose stop
```

Les mots de passe de `.env` ne servent qu'à la création : modifier `.env` ensuite ne les change pas dans Oracle.

## Après un refus de reprise

Le code 4 signifie que la base contient des objets dont l'origine n'est pas prouvée. La garder pour le diagnostic, sans rien supprimer. L'arrêter :

```powershell
docker compose stop
```

Puis installer dans une autre base, avec un autre projet, un autre port et un autre dossier de journaux. Ces variables valent pour la fenêtre PowerShell ouverte :

```powershell
$env:COMPOSE_PROJECT_NAME = 'coop-neuf'; $env:ORACLE_PORT = '11631'; $env:MONGO_PORT = '37131'; $env:NEO4J_HTTP_PORT = '17631'; $env:NEO4J_BOLT_PORT = '17632'; $env:JOURNAL_LOCAL = './journal-neuf'; $env:ECHANGES_LOCAL = './echanges-neuf'
```

```powershell
docker compose up -d --wait oracle
```

```powershell
docker compose exec oracle bash /projet/scripts/installation/installer.sh installer
```

Dans une nouvelle fenêtre, sans ces variables, les commandes visent de nouveau la première base.

## Tester la reprise

Toujours dans un projet d'essai, jamais dans une base à garder. Le test refuse une base déjà utilisée. Il crée neuf bases de travail et ne les supprime pas (environ six minutes) :

```powershell
$env:COMPOSE_PROJECT_NAME = 'coop-essai-reprise'; $env:ORACLE_PORT = '11632'; $env:MONGO_PORT = '37132'; $env:JOURNAL_LOCAL = './journal-essai'; $env:ECHANGES_LOCAL = './echanges-essai'
```

```powershell
docker compose up -d --wait oracle
```

```powershell
docker compose exec oracle bash /projet/tests/integration/executer_c8_reprise.sh tout
```

Les bases de travail (`C8_A`, `C8_B1`…) restent disponibles pour le diagnostic. Après un redémarrage du conteneur, elles sont fermées ; un administrateur les rouvre avec `ALTER PLUGGABLE DATABASE ALL OPEN;`.

Sous Linux, le dossier `journal/` doit être modifiable par l'utilisateur `oracle` du conteneur ; sinon l'installeur s'arrête avant de commencer.
