# integration : installer tout le projet dans une base neuve

Une base Oracle 26ai vide, avec l'image du kit, son propre port (11621), son propre volume et ses propres mots de passe. Rien n'est partagé avec `docker/storage-data` ni avec le kit. Détails, ordre et limites : [C8, installation intégrée](../../docs/fiabilite/C8_installation_integree.md).

Commandes PowerShell, à lancer depuis `docker/integration`.

**1. Créer les mots de passe locaux** (tirés au hasard, écrits dans `.env`, jamais affichés ; un `.env` existant n'est pas modifié) :

```powershell
powershell -ExecutionPolicy Bypass -File .\preparer_env.ps1
```

**2. Démarrer la base** (environ une minute la première fois, 4 Go de mémoire au plus) :

```powershell
docker compose up -d --wait oracle
```

**3. Installer** (environ deux minutes) :

```powershell
docker compose exec oracle bash /projet/scripts/installation/installer.sh installer
```

| Autre action | Commande (après `docker compose exec oracle bash /projet/`) |
|---|---|
| Contrôler les prérequis, sans rien modifier | `scripts/installation/installer.sh prerequis` |
| Continuer après un échec ou une interruption, si c'est sûr | `scripts/installation/installer.sh reprendre` |
| Voir les étapes | `scripts/installation/installer.sh etat` |
| Contrôler une installation terminée | `scripts/installation/installer.sh verifier` |
| Tester avec les comptes métier | `tests/integration/executer_c8.sh metier` |

Un journal par étape est écrit dans `docker/integration/journal/` (ou `JOURNAL_LOCAL`), ignoré par Git.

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
$env:COMPOSE_PROJECT_NAME = 'coop-neuf'; $env:ORACLE_PORT = '11631'; $env:JOURNAL_LOCAL = './journal-neuf'
```

```powershell
docker compose up -d --wait oracle
```

```powershell
docker compose exec oracle bash /projet/scripts/installation/installer.sh installer
```

Dans une nouvelle fenêtre, sans ces variables, les commandes visent de nouveau la première base.

## Tester la reprise

Toujours dans un projet d'essai, jamais dans une base à garder. Le test refuse une base déjà utilisée. Il crée neuf bases de travail et ne les supprime pas (environ quatre minutes) :

```powershell
$env:COMPOSE_PROJECT_NAME = 'coop-essai-reprise'; $env:ORACLE_PORT = '11632'; $env:JOURNAL_LOCAL = './journal-essai'
```

```powershell
docker compose up -d --wait oracle
```

```powershell
docker compose exec oracle bash /projet/tests/integration/executer_c8_reprise.sh tout
```

Les bases de travail (`C8_A`, `C8_B1`…) restent disponibles pour le diagnostic. Après un redémarrage du conteneur, elles sont fermées ; un administrateur les rouvre avec `ALTER PLUGGABLE DATABASE ALL OPEN;`.

Sous Linux, le dossier `journal/` doit être modifiable par l'utilisateur `oracle` du conteneur ; sinon l'installeur s'arrête avant de commencer.
