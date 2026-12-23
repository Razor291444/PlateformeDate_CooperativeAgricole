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
| Continuer après un échec ou une interruption | `scripts/installation/installer.sh reprendre` |
| Voir les étapes | `scripts/installation/installer.sh etat` |
| Contrôler une installation terminée | `scripts/installation/installer.sh verifier` |
| Tester avec les comptes métier | `tests/integration/executer_c8.sh metier` |

Un journal par étape est écrit dans `docker/integration/journal/`, ignoré par Git.

**Arrêter** en gardant les données, puis redémarrer avec l'étape 2 :

```powershell
docker compose stop
```

Les mots de passe de `.env` ne servent qu'à la création : modifier `.env` ensuite ne les change pas dans Oracle. Pour une deuxième base neuve, sans toucher à la première, donner un autre nom et un autre port :

```powershell
$env:ORACLE_PORT = '11624'; docker compose -p coop-autre up -d --wait oracle
```

Sous Linux, le dossier `journal/` doit être modifiable par l'utilisateur `oracle` du conteneur ; sinon l'installeur s'arrête avant de commencer.
