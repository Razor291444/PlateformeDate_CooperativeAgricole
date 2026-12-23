# C4 : deux sessions pour la dernière place

**Responsable :** Ahmed Moubarak LAHLYAL, membre C (fiabilité et sécurité)

## 1. Le problème

Deux clients veulent la dernière place d'un panier au même moment. Chacun lit « 1 place restante », puis réserve. Si rien ne les départage, les deux réservations passent et le panier est sur-réservé.

La version actuelle du projet empêche ce cas. Pour montrer l'anomalie, une **variante volontairement non protégée** a été construite dans un compte Oracle jetable, `COOP_C4`. Ce n'est pas un défaut trouvé dans le package C2 ou le trigger C3 : aucun des deux n'a été modifié.

## 2. Environnement de démonstration

- `COOP_C4` est créé avec les scripts du projet : schéma de Ruben (adaptation 11g de Yasmine sur 11g), C1-C2, puis C3. Il est supprimé à la fin.
- Son mot de passe est tiré au hasard à chaque installation et n'apparaît dans aucun texte SQL. Avant le correctif demandé en revue de C6, c'était celui de `COOP`.
- Son jeu est synthétique. Le panier 101 (Angers) a une capacité de 5 et 4 places confirmées : il reste **une place**. Le panier 102 (Laval) a 5 places libres.
- Chaque session est un processus SQL\*Plus, donc une connexion Oracle distincte. Le numéro de session (SID, série) est affiché et comparé.
- Les données du projet (`COOP`) ne sont pas touchées : leur empreinte est comparée avant et après.

**Niveau d'isolation :** `READ COMMITTED`, celui d'Oracle par défaut. Une requête ne voit que les données validées, et une simple lecture ne pose pas de verrou. B peut donc lire « 1 place » alors que A vient de la prendre sans avoir encore validé.

**Coordination :** les sessions s'attendent par des signaux `DBMS_PIPE` (`A_LU`, `B_LU`, `A_RESERVE`…). Un signal ne valide rien et ne verrouille aucune donnée. L'attente de B est constatée dans `V$SESSION`, pas supposée. Les pauses servent seulement à la lisibilité et aux captures.

## 3. Ce qui change entre les deux versions

| Point | Variante non protégée | Version du projet |
|---|---|---|
| Lecture des places | Sans verrou | Après `SELECT … FOR UPDATE WAIT 10` sur le panier |
| Décision | Avec la valeur lue plus tôt | Avec une valeur relue sous verrou |
| Triggers `TRG_CMD_R08` et `TRG_CMD_CAPACITE` | Désactivés, dans `COOP_C4` seulement | Actifs |
| Journal d'audit | Actif | Actif |
| Résultat | 6 places confirmées pour 5 | 5 places confirmées pour 5 |

## 4. Déroulement

### Avant : dépassement

| Étape | Session A | Session B |
|---|---|---|
| 1 | Lit 1 place restante | |
| 2 | | Lit 1 place restante |
| | *Attend que B ait lu* | *Attend que A ait lu* |
| 3 | Réserve | |
| 4 | | Réserve |
| | *Attend que B ait réservé* | *Attend que A ait réservé* |
| 5 | `COMMIT` | |
| 6 | | `COMMIT` |
| 7 | Constate 6 places pour 5 | Constate 6 places pour 5 |

Les étapes 1 et 2, puis 3 et 4, puis 5 et 6 ont lieu presque en même temps : leur ordre exact peut varier.

### Après : A valide, B est refusée

| Étape | Session A | Session B |
|---|---|---|
| 1 | Réserve Angers et Laval avec le package, sans valider | |
| 2 | | Lit encore 1 place, puis demande la même réservation : **elle attend** |
| 3 | Constate que B l'attend (`enq: TX - row lock contention`) | |
| 4 | `COMMIT` | |
| 5 | | Obtient le verrou, relit 5 places confirmées : `ORA-20107` |
| 6 | Constate une seule réservation | `ROLLBACK` |

B demandait aussi une place à Laval, où il en restait. Rien n'y est réservé : le groupe est refusé en entier. Une opération faite par B avant l'appel est toujours là après le refus ; c'est donc bien l'appelant qui décide de la suite, comme prévu par le contrat de C2.

### Variantes

- **Annulation :** même début, mais A fait `ROLLBACK`. Le verrou est libéré, B relit 1 place et réussit.
- **Délai :** A garde sa transaction ouverte. Après 10 secondes, B reçoit `ORA-20108` et rien n'est réservé pour elle. A valide ensuite.
- **Trigger seul :** la variante non protégée est rejouée avec les triggers actifs. B attend sur le verrou du trigger, puis reçoit `ORA-20003`. Le trigger C3 protège donc aussi une écriture qui ne passe pas par le package. Cette attente-là n'a pas de limite de temps.

## 5. Résultats

Exécutés le 23 décembre 2026 sur Oracle 26ai (23.26.4) et Oracle 11g XE (11.2.0.2). Attendu et observé sont identiques sur les deux versions.

| Scénario | Attendu | Observé | Places à Angers | Durée de la tentative de B |
|---|---|---|---|---|
| `avant` | Deux réservations, dépassement | Deux réservations | **6 pour 5** | Pas d'attente |
| `apres` | B attend, puis `ORA-20107` | `ORA-20107` | 5 pour 5 | 3,1 s (26ai), 2,1 s (11g) |
| `annulation` | B attend, puis réussit | B réussit | 5 pour 5 | 3,1 s (26ai), 2,1 s (11g) |
| `delai` | `ORA-20108` après 10 s | `ORA-20108` | 5 pour 5 | 10,0 s (les deux) |
| `trigger` | B attend, puis `ORA-20003` | `ORA-20003` | 5 pour 5 | 3,1 s (26ai), 2,1 s (11g) |

L'écart de durée vient de la pause choisie : 3 s pour les captures 26ai, 2 s sur 11g.

Après chaque scénario, une troisième connexion vérifie :

- le nombre de places, de commandes et de groupes, sans groupe vide ;
- une trace d'audit par commande validée, et aucune pour la session refusée ;
- aucune session, transaction ou verrou restant ;
- le retour du jeu synthétique à son état initial.

C1, C2, C3 et le nettoyage N1 à N3 ont ensuite été relancés sur les deux versions : tous réussis.

**Preuves :** traces complètes et captures dans `docs/preuves/ahmed/c4/`, décrites dans [l'index des captures](../preuves/ahmed/index_captures.md).

## 6. Reproduire

Depuis `docker/storage-data`, avec les données chargées et C1-C2-C3 installés. Remplacer `oracle` par `oracle11g` pour l'autre version.

Toute la démonstration, assertions comprises :

```powershell
docker compose up -d --wait oracle
docker compose exec oracle bash /projet/tests/concurrency/executer_c4.sh tout
```

Ou étape par étape, avec deux terminaux :

| Terminal | Commande, après `docker compose exec oracle bash /projet/tests/concurrency/executer_c4.sh` |
|---|---|
| 1 | `installer` |
| 1 | `preparer apres` |
| 1 | `session A apres` |
| 2, dans les 2 minutes | `session B apres` |
| 1 | `controler apres` |
| 1 | `supprimer`, à la fin |

Scénarios : `avant`, `apres`, `annulation`, `delai`, `trigger`. Pour les non-régressions :

```powershell
docker compose exec oracle bash /projet/tests/validation/executer_non_regression.sh
docker compose stop oracle
```

`supprimer` ne retire `COOP_C4` que s'il porte le registre créé par la démonstration et si aucune session ne l'utilise. Les groupes validés sont inscrits dans ce registre, `ESSAI_C4_GROUPE`, et le nettoyage ne retire qu'eux.

## 7. Limites

- La démonstration porte sur **deux** sessions et un cas précis. Ce n'est pas un test de charge.
- L'interblocage entre deux groupes n'est pas démontré. Le package l'évite en verrouillant les paniers par identifiant croissant, mais une écriture directe sur plusieurs paniers n'a pas cette garantie.
- Le niveau `SERIALIZABLE` n'est pas testé.
- Une transaction répartie sur plusieurs bases n'est pas concernée ici.
- La limite connue de C3 sur `MERGE` reste inchangée.
