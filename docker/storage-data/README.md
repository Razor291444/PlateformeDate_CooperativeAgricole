# storage-data : environnement Docker du projet

Un conteneur par base, avec les images du kit du cours. Rien ne démarre sans être demandé.

| Profil | Services | Image | Port local | Mémoire max. | Utilité confirmée |
|---|---|---|---|---|---|
| `oracle` | `oracle` | `gvenzl/oracle-free:23-slim` | 11521 | 4 Go | Développement et tests (ADR-01) |
| `oracle11g` | `oracle11g` | `gvenzl/oracle-xe:11-slim` | 11522 | 2 Go | Compatibilité 11g visée par le chargement L2 |
| `mongodb` | `configsvr1`, `shard1a`, `shard2a`, `shard3a`, `mongos` | `mongo:8.0` | 37017 | 768 Mo chacun | Cluster shardé demandé en L6 |

L'image Oracle 11g ne vient pas du kit, qui ne fournit que la 26ai. Les ports n'écoutent que sur `127.0.0.1` et diffèrent de ceux du kit.

Toutes les commandes se lancent dans PowerShell, depuis `docker/storage-data`.

## 1. Première installation

```powershell
Copy-Item .env.example .env
notepad .env
```

Choisir `ORACLE_PASSWORD` et `APP_USER_PASSWORD` : lettres et chiffres, en commençant par une lettre. `.env` est ignoré par Git. Ces mots de passe ne servent qu'à la **création** d'une base : modifier `.env` ensuite ne les change pas dans Oracle.

### Changer le mot de passe du projet

Dans chaque base, donner le même nouveau mot de passe (12 à 30 lettres et chiffres). La saisie n'est pas affichée :

```powershell
docker compose exec oracle bash /outils/changer_mdp_projet.sh
docker compose exec oracle11g bash /outils/changer_mdp_projet.sh
```

Reporter ensuite ce mot de passe dans `.env` (`APP_USER_PASSWORD`), puis recréer les conteneurs. Les volumes et les données restent :

```powershell
docker compose up -d --wait oracle oracle11g
```

Mettre aussi à jour les connexions enregistrées, par exemple dans SQL Developer.

Télécharger les images sans rien démarrer :

```powershell
docker compose --profile oracle --profile oracle11g --profile mongodb pull
```

## 2. Oracle

Remplacer `oracle` par `oracle11g` pour l'autre version.

| Action | Commande |
|---|---|
| Démarrer et attendre | `docker compose up -d --wait oracle` |
| Vérifier l'état | `docker compose ps -a` |
| Lire le journal | `docker compose logs --tail 50 oracle` |
| Arrêter | `docker compose stop oracle` |
| Redémarrer | `docker compose restart oracle` |

Charger le schéma et les CSV, une fois par base :

```powershell
docker compose exec oracle bash /outils/charger_donnees.sh
```

Installer et tester C1-C2, puis C3 :

```powershell
docker compose exec oracle bash /outils/executer_sql.sh sql/06_transactions/00_installer_c1_c2.sql
docker compose exec oracle bash /outils/executer_sql.sh sql/06_transactions/08_installer_c3.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c1_triggers_audit_demo.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c2_commande_groupee_test.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c1_c2_nettoyage_test.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c3_capacite_test.sql
```

Démonstration C4 à deux sessions, tests C5 d'erreur et d'annulation, tests C6 des droits d'accès, tests C7 de la sécurité par ligne (26ai seulement), puis relance des tests C1 à C3 :

```powershell
docker compose exec oracle bash /projet/tests/concurrency/executer_c4.sh tout
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh tout
docker compose exec oracle bash /projet/tests/validation/c6/executer_c6.sh tout
docker compose exec oracle bash /projet/tests/validation/c7/executer_c7.sh tout
docker compose exec oracle bash /projet/tests/validation/executer_non_regression.sh
```

Le dépôt est monté en lecture seule : un script modifié est utilisable tout de suite. Ouvrir une session SQL\*Plus :

```powershell
docker compose exec oracle bash /outils/executer_sql.sh
```

Depuis SQL Developer : hôte `localhost`, utilisateur `COOP`, mot de passe de `.env`, et :

- 26ai : port `11521`, **nom de service** `FREEPDB1` ;
- 11g : port `11522`, **SID** `XE`.

## 3. MongoDB

Premier démarrage, avec l'initialisation du cluster :

```powershell
docker compose --profile mongodb up -d
docker compose run --rm mongo-init
```

| Action | Commande |
|---|---|
| Démarrer et attendre | `docker compose --profile mongodb up -d --wait` |
| Vérifier les shards | `docker compose exec mongos mongosh --quiet --eval "sh.status()"` |
| Ouvrir une session | `docker compose exec mongos mongosh` |
| Arrêter | `docker compose --profile mongodb stop` |
| Redémarrer | `docker compose --profile mongodb restart` |

Le cluster est vide : modèle, chargement et clé de shard relèvent de D6. Il n'a pas d'authentification, comme celui du kit : usage local uniquement.

Différence avec le kit : le serveur de configuration reçoit `--dbpath /data/db`, pour que ses données aillent explicitement dans le volume nommé.

## 4. Tout arrêter

```powershell
docker compose --profile "*" stop
```

**Ne jamais ajouter `-v` à `docker compose down`** : cette option efface les données de toutes les bases. `down` sans `-v` retire les conteneurs et garde les volumes.

## 5. Données et volumes

| Volume | Contenu |
|---|---|
| `storage-data_oracle26ai-donnees` | Oracle 26ai |
| `storage-data_oracle11g-donnees` | Oracle 11g |
| `storage-data_mongo-config-donnees` | Configuration du cluster MongoDB |
| `storage-data_mongo-shard1-donnees`, `…shard2…`, `…shard3…` | Un volume par shard |

Les volumes du kit (`bdd-relationnel_*`, `bdd-mongodb-cluster_*`, `bdd-nosql_*`) ne sont ni utilisés ni modifiés. Ne jamais monter un volume Oracle dans une autre version d'Oracle.

### Reprendre des données d'une autre base Oracle

Les données du projet n'ont pas besoin d'être migrées : `charger_donnees.sh` les recrée depuis les CSV. Pour un schéma personnel, passer par un export Data Pump. Exemple avec le compte `club` du kit, à démarrer au préalable :

1. Dans la source, avec un compte administrateur connecté à `FREEPDB1` :

   ```sql
   CREATE DIRECTORY REPRISE AS '/tmp';
   GRANT READ, WRITE ON DIRECTORY REPRISE TO club;
   ```

2. Exporter, puis copier le fichier :

   ```powershell
   docker exec -it oracle-bdd expdp club@//localhost/FREEPDB1 schemas=CLUB directory=REPRISE dumpfile=reprise.dmp
   docker cp oracle-bdd:/tmp/reprise.dmp .
   docker compose cp reprise.dmp oracle:/tmp/reprise.dmp
   ```

3. Dans `storage-data`, avec `SYSTEM` connecté à `FREEPDB1` :

   ```sql
   CREATE DIRECTORY REPRISE AS '/tmp';
   CREATE USER CLUB_REPRISE NO AUTHENTICATION QUOTA UNLIMITED ON USERS;
   ```

4. Importer dans ce schéma séparé, pour ne pas écraser `COOP` :

   ```powershell
   docker compose exec oracle impdp system@//localhost/FREEPDB1 directory=REPRISE dumpfile=reprise.dmp remap_schema=CLUB:CLUB_REPRISE
   ```

Le mécanisme a été vérifié entre deux conteneurs 26ai, avec le schéma du projet (369 745 commandes). Il n'a **pas** été exécuté sur la base du kit. Ne pas ajouter le fichier `.dmp` à Git.

## 6. Vérifications effectuées

Le 23/12/2026, sorties dans [`docs/preuves/ahmed/`](../../docs/preuves/ahmed/) :

| Contrôle | Résultat | Preuve |
|---|---|---|
| Chargement, C1, C2 et nettoyage | Réussis sur 26ai et 11g | `storage_data_oracle.txt`, `storage_data_oracle11g.txt` |
| Arrêt, redémarrage, recréation du conteneur | Données identiques sur les deux versions | `storage_data_persistance.txt` |
| Cluster MongoDB | 3 shards, document témoin conservé après redémarrage | `storage_data_mongodb.txt` |

## 7. Images

| Image | État local | Empreinte |
|---|---|---|
| `gvenzl/oracle-free:23-slim` | Disponible | `sha256:48a3d9db7fa7…` |
| `gvenzl/oracle-xe:11-slim` | Disponible | `sha256:a546a62d6574…` |
| `mongo:8.0` | Disponible | `sha256:409c6c0c6251…` |

Un tag peut évoluer : l'empreinte identifie la version testée.

### À ajouter après décision de l'équipe

Les deux moteurs de L7 ne sont pas encore choisis dans le dépôt. Le kit propose les images suivantes, **ni configurées ici, ni téléchargées** :

- `redis:8` ;
- `cassandra:5.0` ;
- `elasticsearch:9.5.5` ;
- `neo4j:5.26-community`.

MySQL et etcd, présents dans le kit, n'ont pas d'usage prévu : l'ADR-01 retient Oracle.

## 8. En cas de problème

- **`required variable … is missing`** : `.env` est absent ou incomplet.
- **Port occupé** : changer le port dans `.env`, puis relancer `up`.
- **`charger_donnees.sh` refuse de charger** : le schéma contient déjà les données. Il ne les écrase pas.
