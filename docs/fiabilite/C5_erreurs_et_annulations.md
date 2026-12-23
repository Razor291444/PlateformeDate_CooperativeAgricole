# C5 : erreurs et annulations sans réservation partielle

**Responsable :** Ahmed Moubarak LAHLYAL, membre C (fiabilité et sécurité)

Résultat : aucune réservation partielle n'a été trouvée après une erreur ou une annulation faite selon les règles ci-dessous. Le package C2 et le trigger C3 n'ont pas eu besoin de correction.

## 1. Trois annulations différentes

| Type | Quand | Ce qui se passe | Ce qui reste |
|---|---|---|---|
| **`ROLLBACK` de l'appelant** | La réservation n'est pas encore validée | Oracle défait la transaction | Rien : ni groupe, ni commande, ni trace |
| **Échec pendant la création** | Une ligne est refusée ou une erreur survient | Le package revient à son point de sauvegarde et transmet l'erreur | Les opérations faites par l'appelant avant l'appel |
| **Annulation métier** | Le groupe est déjà validé | Ses commandes passent à `ANNULEE` et les places sont libérées | Tout l'historique : groupe, commandes, quantités et traces |

Une annulation métier n'est pas une suppression.

**Le package ne propose pas de procédure d'annulation métier.** Les tests la réalisent avec une instruction SQL explicite :

```sql
UPDATE COMMANDE SET statut = 'ANNULEE'
 WHERE id_groupe = :groupe AND statut = 'CONFIRMEE';
COMMIT;
```

## 2. Règle à retenir pour l'annulation métier

- **Une seule instruction pour tout le groupe** est sûre : si une ligne échoue, Oracle annule toute l'instruction (H1).
- **Une boucle commande par commande ne l'est pas.** Si l'erreur est interceptée, les premières commandes restent annulées dans la transaction, et un `COMMIT` rendrait cet état définitif (H2).
- Avec une boucle, il faut donc un point de sauvegarde (H3) :

```sql
SAVEPOINT avant_annulation;
BEGIN
    -- boucle d'annulation
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT avant_annulation;
        RAISE;
END;
```

H2 est un mauvais usage montré exprès. Aucun script du projet ne procède ainsi.

## 3. Ce qui existait et ce qui a été ajouté

| Exigence C5 | Test existant | Couverture | Complément C5 |
|---|---|---|---|
| A. Groupe sur plusieurs sites | C2, scénario A | Suffisante | Repris comme groupe de référence |
| B. Une ligne impossible | C2, scénario B | Code exact, mais totaux seulement | Comparaison ligne par ligne, places par panier, et contrôle après `COMMIT` |
| C. Valeurs invalides | C2, scénarios C et D | 10 refus avec code exact | 5 cas repris avec le message exact et les places par panier |
| D. Erreur après une écriture | C2, scénario I | Annulation prouvée, écriture préalable non montrée | Contenu des tables relevé au moment de l'erreur |
| E. Opérations antérieures | C2, scénarios F et I | Bonne | Point de sauvegarde vérifié après une modification |
| F. `ROLLBACK` après succès | C2, scénario G | Groupe et traces, sans les places | Places par panier avant et après |
| G. Annulation métier | C1 et C3, une commande à la fois | Pas de groupe | Nouveau, relu depuis une autre connexion |
| H. Échec de l'annulation métier | Aucun | Aucune | Nouveau |
| I. Réutilisation des places | C3, une place après suppression | Partielle | Nouveau, après annulation d'un groupe |
| Attente et délai de verrou | C4 | Suffisante | Aucun |

## 4. Environnement et méthode

Les erreurs volontaires n'ont pas leur place dans le schéma partagé. Les tests créent donc un compte jetable, `COOP_C5`, avec les scripts du projet : schéma de Ruben (adaptation 11g de Yasmine sur 11g), C1-C2, puis C3. Le jeu d'essai et le nettoyage sont ceux de C1-C2.

- **Mot de passe :** `COOP_C5` a le sien, tiré au hasard et absent de tout texte SQL. Avant le correctif demandé en revue de C6, c'était celui de `COOP`.
- **Erreur volontaire :** deux triggers propres à `COOP_C5` lèvent `ORA-20930` à l'écriture choisie. Le package n'est pas modifié.
- **Avant tout `ROLLBACK` :** après un refus, le contenu de `GROUPE`, `COMMANDE` et `AUDIT_COMMANDE` est comparé ligne par ligne avec celui d'avant l'appel.
- **Erreur exacte :** chaque refus exige un code et un message précis. Une autre erreur, comme un objet absent, compte comme un échec.
- **Trois connexions successives :** création et annulation, relecture et réutilisation, puis nettoyage.

## 5. Résultats

Exécutés le 23 décembre 2026 sur Oracle 26ai (23.26.4) et 11g XE (11.2.0.2) : **85 contrôles réussis sur chaque version**, avec les mêmes résultats.

| Scénario | Attendu | Observé | Preuve |
|---|---|---|---|
| A. Groupe sur trois sites | 3 commandes, 3 traces | Conforme : Angers 2/10, Laval 3/5, Le Mans 1/3 | `*_tests_c5.txt` |
| B. Le Mans impossible | `ORA-20107`, rien d'écrit | Conforme, y compris après `COMMIT` | `C5_01` |
| C. Client, panier, quantité, montant, date | `-20104`, `-20105`, `-20102`, `-20103`, `-20106` | Conforme, rien d'écrit | `*_tests_c5.txt` |
| D. Erreur à la 2e insertion | La 1re commande était écrite, puis tout est annulé | Un groupe, une commande et une trace de plus au moment de l'erreur ; zéro après | `C5_02` |
| E. Opération antérieure | Conservée avec ses traces, point de sauvegarde utilisable | Conforme pour un refus et pour une erreur en cours d'écriture | `C5_05` |
| F. `ROLLBACK` après succès | Groupe, commandes, traces et places reviennent à l'état d'avant | Conforme | `C5_03` |
| G. Annulation métier validée | 3 commandes `ANNULEE`, places libérées, historique gardé | Conforme depuis une nouvelle connexion | `C5_04` |
| H1. Erreur, une seule instruction | Rien ne change | Conforme | `*_tests_c5.txt` |
| H2. Erreur, boucle sans protection | Annulation partielle, défaite par `ROLLBACK` | 1 commande annulée sur 3, puis état d'avant | `*_tests_c5.txt` |
| H3. Erreur, boucle avec `SAVEPOINT` | Rien ne change, opération antérieure gardée | Conforme | `*_tests_c5.txt` |
| I. Places libérées | Réutilisables, sans dépassement | 3 places au Mans acceptées ; une de plus : `ORA-20107` ; reconfirmer l'ancien groupe : `ORA-20003` | `*_tests_c5.txt` |

**Les tests savent échouer :** avec un package volontairement saboté, sans retour au point de sauvegarde, 6 contrôles échouent (vérifié sur 26ai, sans preuve conservée).

**Non-régression :** C1, C2, C3, le nettoyage N1 à N3 et les cinq scénarios C4 ont été relancés avec succès sur les deux versions (`C5_06`).

**Retour à l'état initial :** le schéma `COOP` a la même empreinte avant et après, avec ses 31 paniers sur-réservés. `COOP_C5` est supprimé, sans session ni transaction restante. Les séquences de `COOP` ont avancé pendant les non-régressions : c'est normal, Oracle ne rend pas un numéro déjà tiré. Des trous dans la numérotation sont sans effet, donc elles n'ont pas été réinitialisées.

Traces et captures : `docs/preuves/ahmed/c5/`, décrites dans [l'index des captures](../preuves/ahmed/index_captures.md).

## 6. Reproduire

Depuis `docker/storage-data`. Remplacer `oracle` par `oracle11g` pour l'autre version.

```powershell
docker compose up -d --wait oracle
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh tout
docker compose exec oracle bash /projet/tests/validation/executer_non_regression.sh
docker compose exec oracle bash /projet/tests/concurrency/executer_c4.sh tout
docker compose stop oracle
```

Lancer ces commandes l'une après l'autre : plusieurs tests comparent l'état de toute la base.

Pour rejouer une capture :

```powershell
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh installer
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh capture c5_04_annulation_metier
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh supprimer
```

## 7. Limites

- Il n'existe pas d'API d'annulation métier. Une application doit appliquer elle-même la règle de la section 2.
- L'annulation d'un groupe pendant qu'une autre session réserve n'est pas testée. C4 couvre deux réservations simultanées.
- Une coupure de connexion ou un arrêt brutal du serveur ne sont pas testés.
- Rien n'empêche aujourd'hui de reconfirmer une commande `ANNULEE` s'il reste de la place.
