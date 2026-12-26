# C3 : empêcher les nouvelles sur-réservations

**Responsable :** Ahmed Moubarak LAHLYAL, membre C (fiabilité et sécurité)

## 1. Le défaut

Le jeu fourni contient 31 paniers déjà en sur-réservation, pour 54 places en trop. Le trigger `TRG_CMD_CAPACITE` de Ruben bloque bien les dépassements, mais il ne regarde que le total final. Il refuse donc aussi ce qui améliore la situation :

- annuler ou diminuer une commande si le panier reste au-dessus de sa capacité ;
- insérer une commande `ANNULEE`, qui ne prend pourtant aucune place.

Avant correction, 17 annulations sur 31 étaient refusées. Le constat fait pendant C1 donnait 9 sur 31 : il annulait une autre commande de chaque panier. C3 annule la plus petite, le cas le plus défavorable.

## 2. La règle appliquée

Pour chaque panier touché par une instruction :

> variation = places confirmées après − places confirmées avant
>
> Refus `ORA-20003` si la variation est positive **et** si le total confirmé dépasse la capacité.

| Opération | Panier normal | Panier historiquement sur-réservé |
|---|---|---|
| Réservation, hausse, `ANNULEE` → `CONFIRMEE`, arrivée d'un autre panier | Acceptée jusqu'à la capacité exacte | Refusée |
| Annulation, diminution, départ vers un autre panier, suppression | Acceptée | Acceptée, même si le panier reste au-dessus |
| Opération sans place supplémentaire | Acceptée | Acceptée |

**Anomalies historiques :** elles ne sont ni corrigées ni masquées. Aucune commande n'est supprimée et aucune capacité n'est augmentée. Un panier sur-réservé peut seulement descendre : après une diminution, il ne peut pas remonter au-dessus de sa capacité.

## 3. Le correctif

`06_c3_trg_cmd_capacite.sql` remplace le trigger par `CREATE OR REPLACE`, sous le même nom. Il n'y a donc qu'une seule règle de capacité active. Le fichier de Ruben n'est pas modifié.

| Point | Choix |
|---|---|
| Plusieurs lignes | Les variations sont cumulées par panier, puis contrôlées à la fin de l'instruction |
| Changement de panier | Places retirées de l'ancien, ajoutées au nouveau. Un refus annule toute l'instruction |
| Table mutante | `COMMANDE` n'est relue qu'à la fin de l'instruction |
| Suppression | Elle ne peut que libérer des places : aucun contrôle nécessaire, l'audit la trace |
| Verrou | Le même qu'avant : la ligne du panier d'arrivée, avant la modification |
| Package C2 | Aucun changement. Il verrouille toujours les paniers par identifiant croissant avant d'insérer |

Une instruction directe sur plusieurs paniers les verrouille dans l'ordre des lignes, comme avec le trigger initial. Pour réserver sur plusieurs paniers, passer par le package.

## 4. Installation

Dans cet ordre : schéma, chargement des données, `00_installer_c1_c2.sql`, puis `08_installer_c3.sql`.

L'installeur C3 vérifie que C1-C2 est en place, remplace le trigger, puis contrôle sa version, sa validité et son activation. Il peut être relancé et ne touche à aucune donnée.

- **Si le schéma de Ruben est réinstallé**, son trigger initial revient : relancer `08_installer_c3.sql`.
- **Pour revenir en arrière**, exécuter le bloc `CREATE OR REPLACE TRIGGER TRG_CMD_CAPACITE` de `sql/01_schema/01_schema_oracle.sql`.

## 5. Reproduire les tests

Depuis `docker/storage-data`, données déjà chargées. Remplacer `oracle` par `oracle11g` pour Oracle 11g.

```powershell
docker compose up -d --wait oracle
docker compose exec oracle bash /outils/executer_sql.sh sql/06_transactions/08_installer_c3.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c3_capacite_test.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c1_triggers_audit_demo.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c2_commande_groupee_test.sql
docker compose exec oracle bash /outils/executer_sql.sh tests/validation/c1_c2_nettoyage_test.sql
docker compose stop oracle
```

Lancer les tests l'un après l'autre : chacun compare l'état de toute la base avant et après. Avec le trigger initial, `c3_capacite_test.sql` finit en erreur : c'est la preuve « avant ».

## 6. Résultats

Exécutés le 23 décembre 2026 sur Oracle 26ai et 11g, avec les mêmes résultats.

| Scénario | Attendu | Avant C3 | Avec C3 |
|---|---|---|---|
| A. Places disponibles | Accepté | Conforme | Conforme |
| B. Capacité exacte | Accepté | Conforme | Conforme |
| C. Une place de trop | Refusé, ni commande ni trace | Conforme | Conforme |
| D. Annulation, paniers historiques | 31 acceptées | **14/31** | 31/31, dont 17 encore au-dessus |
| E. Diminution, paniers historiques | 31 acceptées | **14/31** | 31/31, dont 17 encore au-dessus |
| F. Augmentation, paniers historiques | 31 refusées | Conforme | 31/31 |
| F2. Diminution puis remontée | Diminution acceptée, remontée refusée | **0/17** | 17/17 |
| G. `ANNULEE` → `CONFIRMEE` | Selon les places | Conforme | Conforme |
| H. Commande `ANNULEE`, paniers historiques | 31 acceptées | **0/31** | 31/31 |
| I1 à I4. Changement de panier | Selon la destination, rien de partiel | Conforme | Conforme |
| I5. Déplacée et annulée ensemble | 31 acceptées | **0/31** | 31/31 |
| J1, J2, J4, J6 à J9. Plusieurs lignes | Effet cumulé contrôlé | Conforme | Conforme |
| J3. Échange neutre, paniers historiques | 31 acceptés | **0/31** | 31/31 |
| J5. 31 annulations en une instruction | Acceptées | **Refusées** | 31/31 |
| K. Suppression | Places libérées et trace | Conforme | Conforme |
| L. `ROLLBACK` | État identique | Conforme | Conforme |
| Total | 30 contrôles | **8 écarts** | 30 réussis |

C1, C2 et le nettoyage N1 à N3 ont été relancés avec C3 : tous réussis. La base retrouve à chaque fois les mêmes commandes, statuts, quantités, capacités et sur-réservations. Les séquences avancent, ce qui est normal dans Oracle.

**Preuves** dans `docs/preuves/ahmed/`, pour `oracle26ai` et `oracle11g` : `c3_*_1_avant_correctif.txt`, `c3_*_2_apres_correctif.txt` et `c3_*_3_non_regression_c1_c2.txt`.

**Vérifications complémentaires**, sans preuve conservée :

- deux versions volontairement fausses du trigger ont été détectées par les tests, avec 3 et 10 écarts (26ai) ;
- le cumul repart bien de zéro quand Oracle redémarre une instruction après une attente (26ai et 11g, sur une table jetable).

## 7. Limites

- **Concurrence.** Tous les tests C3 utilisent une seule session. La démonstration à deux sessions est dans [C4_concurrence.md](C4_concurrence.md).
- **`MERGE` neutre sur un panier déjà sur-réservé.** Oracle tient un cumul séparé pour les parties `UPDATE` et `INSERT` d'un `MERGE`. Si l'une libère une place et l'autre en prend une, l'instruction est refusée (J10). Elle ne crée jamais de dépassement, et deux instructions `UPDATE` puis `INSERT` posent la même limite, car la seconde est une vraie réservation. Aucun script du projet n'utilise `MERGE` sur `COMMANDE` hors de ce test.
- **Ordre des opérations.** Le contrôle a lieu à chaque instruction, pas au `COMMIT`.
- **Trigger désactivé.** Pendant le chargement, le trigger est désactivé : aucune règle de capacité ne s'applique alors.
- **Niveau `SERIALIZABLE`** non testé.
