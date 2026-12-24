# Dénormalisation mesurée : `MV_CA_SITE_MOIS` (A6, L3)

**Décision proposée :** garder le modèle en 3NF comme source de vérité et y ajouter une seule copie calculée, la vue matérialisée `MV_CA_SITE_MOIS`. Elle donne le chiffre d'affaires et le nombre de commandes confirmées, par mois et par site.

**Résultat :** la question « quel est le meilleur site de chaque mois ? » passe de 2 464 à 2 lectures logiques, avec le même résultat. En échange, les chiffres datent de la dernière actualisation.

La vue, sa définition et la première mesure sont d'Amine (L5). Les nouvelles mesures, le coût de maintenance et les tests de fraîcheur, d'échec et d'accès ont été ajoutés pour A6 ([contributions](#9-contributions-et-sources)).

## 1. Besoin

Le suivi commercial compare les sites mois par mois. Avec le modèle normalisé, chaque consultation relit toutes les commandes :

1. `COMMANDE` donne la date, le montant et le statut, mais pas le site ;
2. `PANIER` donne le site de la commande ;
3. `SITE` donne son nom ;
4. Oracle regroupe ensuite 340 714 commandes confirmées en 78 totaux, puis classe les sites.

Or ces totaux changent peu : seules les commandes ajoutées ou modifiées depuis la dernière consultation les font bouger.

## 2. Ce qui est dénormalisé

| Colonne | Contenu | Déjà présent dans le modèle ? |
|---|---|---|
| `mois` | Mois de `COMMANDE.date_commande`, `AAAA-MM` | Oui, calculable |
| `site` | `SITE.nom` | Oui, copie |
| `ca_mensuel` | Somme des montants des commandes `CONFIRMEE` | Oui, calculable |
| `nb_commandes` | Nombre de commandes `CONFIRMEE` | Oui, calculable |

La redondance est volontaire. La consultation n'a plus ni les deux jointures ni le regroupement à refaire : elle lit 78 lignes.

**Différence avec une vue ordinaire.** Une vue SQL n'enregistre que le texte de la requête : Oracle refait le calcul à chaque lecture, et le résultat est toujours à jour. Une vue matérialisée enregistre aussi les lignes : la lecture est immédiate, mais le résultat peut être ancien.

**Ce que la vue ne doit pas faire.** Elle sert aux statistiques. Les places disponibles restent calculées dans la transaction, sur `COMMANDE` et `PANIER`, avec les triggers du projet : une donnée ancienne y permettrait une sur-réservation.

**Grain : un mois et un nom de site.** Les quatre noms actuels sont différents, mais aucune contrainte `UNIQUE` ne protège `SITE.nom`. Deux sites de même nom seraient additionnés sur une seule ligne. Le script de création refuse donc de démarrer si un nom est en double ; il ne surveille pas les ajouts suivants. Regrouper par `id_site` supprimerait ce risque, mais changerait la vue mesurée par Amine : il faudrait refaire toutes les mesures.

## 3. Mesures avant et après

Trois séries, à ne pas mélanger :

| Mesure | Amine, avant | Amine, après | Rejeu, avant | Rejeu, après | A6, avant | A6, après |
|---|---:|---:|---:|---:|---:|---:|
| Lectures logiques (`Buffers`) | 2 464 | 2 | 2 464 | 2 | 2 480 | 2 |
| Temps du plan (`A-Time`) | 0,44 s | 0,01 s | 0,15 s | 0,01 s | 0,16 s | 0,01 s |
| Durée SQL\*Plus de la requête | 0,57 s | 0,02 s | 0,18 s | 0,02 s | 0,18 s | 0,01 s |
| Lignes affichées (meilleurs sites) | 26 | 26 | 26 | 26 | 26 | 26 |

- **Amine :** ses captures, sur son poste.
- **Rejeu :** ses deux scripts, sans modification, dans la base d'essai A6.
- **A6 :** les scripts de `sql/05_normalization/`, dans la même base.

`Buffers` compte les blocs lus en mémoire ou sur disque, pas les seules lectures sur disque. `A-Time` est le temps mesuré dans le plan ; la durée SQL\*Plus ajoute l'échange avec le client et l'affichage.

Les plans et les requêtes sont les mêmes que ceux d'Amine (`Plan hash value` 301751533 et 1722730797). Les 16 lectures de plus de la série A6 viennent de `PANIER` (207 au lieu de 191). Entre le rejeu et cette série, les répétitions du test de fraîcheur y avaient ajouté puis supprimé un panier ; c'est l'explication la plus probable.

**Dix exécutions de suite** (temps dans la base, sans affichage, donc non comparable au tableau précédent) :

| Opération | Durée médiane | Minimum à maximum | Lectures logiques | Lectures physiques |
|---|---:|---:|---:|---:|
| Calcul direct | 138,63 ms | 108,31 à 163,58 ms | 2 480 | 0 |
| Lecture de la vue | 0,20 ms | 0,10 à 0,26 ms | 2 | 0 |
| Actualisation complète | 198,80 ms | 143,99 à 209,76 ms | 3 154 (médiane) | 0 |

**Conditions.** Oracle AI Database 26ai Free 23.26.4, image Docker du kit, 2 processeurs et 1,5 Go de mémoire SGA au plus ; 369 745 commandes (18 Mo), 22 857 paniers, 4 sites ; seuls index : les clés primaires ; pas de statistiques calculées (échantillonnage dynamique) ; données déjà en mémoire ; une seule session. Tout le projet est installé, sécurité par ligne C7 comprise. Ce n'est pas un test de charge.

## 4. Même résultat

Le script `05_a6_verifier_egalite.sql` compare toutes les lignes et les quatre colonnes, dans les deux sens :

| Contrôle | Résultat |
|---|---:|
| Lignes du calcul direct | 78 |
| Lignes de la vue | 78 |
| Direct `MINUS` vue | 0 |
| Vue `MINUS` direct | 0 |
| Doublons (mois, site) | 0 |

Les 78 lignes sont tous les totaux, soit 26 mois pour 3 sites ayant des commandes. Les 26 lignes de la section 3 sont seulement le gagnant de chaque mois. Amine avait aussi trouvé 78, 78 et 0 différence.

## 5. Coût de maintenance

| Coût | Amine | Rejeu | A6 |
|---|---:|---:|---:|
| Construction initiale (SQL\*Plus) | 1,84 s | 0,47 s | 0,43 s |
| Une actualisation complète (SQL\*Plus) | 0,82 s | 0,40 s | 0,23 s |
| Stockage de la vue | non mesuré | non mesuré | 64 Ko |
| Stockage de son index `I_SNAP$_…` | non mesuré | non mesuré | 64 Ko |
| Journalisation (redo) par actualisation | non mesuré | non mesuré | 77 Ko (médiane) |

- **Le stockage est négligeable :** 128 Ko, contre 18 Mo pour `COMMANDE`. L'index est créé par Oracle. Les 12 Mo de `IX_CMD_PANIER_STATUT` cités dans L5 concernent un autre objet.
- **L'actualisation refait tout le calcul :** elle relit les trois tables, supprime les 78 lignes et les réinsère, même si une seule commande a changé. Son coût suit la taille de `COMMANDE`.
- **Il faut aussi la surveiller :** quelqu'un doit la lancer, contrôler sa date et corriger un échec.

### Seuil de rentabilité (calculé)

La vue fait gagner du temps si `N × (temps direct − temps de la vue) > temps d'actualisation`, où `N` est le nombre de consultations entre deux actualisations. Chaque ligne utilise des mesures de même nature :

| Mesures utilisées | Calcul | `N` minimum |
|---|---|---:|
| Amine, SQL\*Plus | 0,82 / (0,57 − 0,02) = 1,49 | 2 |
| Rejeu, SQL\*Plus | 0,40 / (0,18 − 0,02) = 2,50 | 3 |
| A6, SQL\*Plus | 0,23 / (0,18 − 0,01) = 1,35 | 2 |
| A6, médianes de dix exécutions | 198,80 / (138,63 − 0,20) = 1,44 | 2 |

Deux à trois consultations suffisent donc. Le nombre réel de consultations n'est pas connu : supposer qu'il dépasse trois par jour est une **hypothèse**. Le gain par consultation reste modeste sur ce volume (0,14 s ici, 0,55 s chez Amine). Il devient utile si plusieurs personnes ou un tableau de bord posent souvent cette question.

## 6. Fraîcheur des données

`REFRESH COMPLETE ON DEMAND` signifie que la vue ne change **jamais** seule : ni une nouvelle commande, ni une annulation ne la mettent à jour. Il faut lancer `04_a6_actualiser_vue.sql`.

Test exécuté (`a6_fraicheur_test.sql`), Site Angers, décembre 2026 :

| Étape | Calcul direct | Vue | Constat |
|---|---:|---:|---|
| A. Après une actualisation | 162 277 | 162 277 | Identiques |
| B. Commande d'essai de 1 000, validée | 163 277 | 162 277 | La vue est ancienne |
| C. Actualisation | 163 277 | 163 277 | Identiques |
| D. Suppression de l'essai, puis actualisation | 162 277 | 162 277 | État de départ retrouvé |

L'actualisation valide la transaction en cours : un `ROLLBACK` ne suffirait pas à nettoyer. Le test supprime donc ses propres lignes par leur identifiant exact, puis actualise de nouveau. Les commandes et les paniers ont la même empreinte qu'au départ, et les 31 paniers sur-réservés de l'historique sont toujours là.

**Règle proposée :**

1. actualiser après chaque chargement de données ;
2. ensuite, une fois par nuit : le suivi est mensuel, un retard d'un jour au plus reste acceptable. À raison d'environ 430 commandes confirmées par jour (moyenne calculée), cela représente à peu près 3 % d'un mois complet ;
3. afficher la date de dernière actualisation (`USER_MVIEWS.LAST_REFRESH_END_TIME`) à côté des chiffres ;
4. utiliser le calcul direct pour une clôture ou un contrôle.

**Aucune tâche automatique n'est installée.** L'actualisation est manuelle aujourd'hui.

**Si l'actualisation échoue** (`a6_echec_actualisation_test.sql`) : une vraie erreur a été provoquée en renommant un instant `SITE.nom`. Oracle rend `ORA-12008`, et la vue garde ses 78 anciennes lignes. Les lecteurs ne voient donc ni erreur ni table vide, mais des chiffres qui vieillissent sans alerte, d'où la date à afficher. Après correction, une nouvelle actualisation suffit. Ce comportement vient de `atomic_refresh => TRUE`, écrit dans le script : avec `FALSE`, Oracle vide d'abord la table (non testé).

## 7. Sécurité

La sécurité par ligne (C7) filtre `COMMANDE`, pas cette copie. **Un droit de lecture sur la vue montrerait les chiffres de tous les sites**, y compris à un agent limité à un seul.

- Aucun `GRANT` n'est donné, ni à `PUBLIC`, ni à un rôle. Seul le propriétaire du schéma lit et actualise la vue.
- Testé : les six comptes métier de C6 reçoivent `ORA-00942` en la lisant. Après A6, les 13 droits de la matrice C6 et les quatre politiques C7 sont inchangés.
- Non testé : un accès de reporting autorisé, puisqu'il n'existe pas.

Pour ouvrir cet accès plus tard, il faudrait une décision de l'équipe, une ligne de plus dans la matrice C6 et un test par compte. Un profil qui voit déjà tous les sites, comme l'analyste, pourrait recevoir `SELECT`. Un agent devrait passer par une vue filtrée sur ses sites autorisés, jamais par la vue matérialisée elle-même.

La vue ne contient aucune donnée personnelle.

## 8. Reproduire

**Scripts**

| Fichier | Rôle |
|---|---|
| [`01_a6_calcul_direct.sql`](../../sql/05_normalization/01_a6_calcul_direct.sql) | Mesure avant |
| [`02_a6_creer_vue.sql`](../../sql/05_normalization/02_a6_creer_vue.sql) | Création ; refuse si le nom est pris |
| [`03_a6_consulter_vue.sql`](../../sql/05_normalization/03_a6_consulter_vue.sql) | Mesure après |
| [`04_a6_actualiser_vue.sql`](../../sql/05_normalization/04_a6_actualiser_vue.sql) | Actualisation, date, stockage |
| [`05_a6_verifier_egalite.sql`](../../sql/05_normalization/05_a6_verifier_egalite.sql) | Comparaison dans les deux sens |
| [`a6_mesures_repetees.sql`](../../tests/performance/a6_mesures_repetees.sql) | Dix exécutions et seuil |
| [`a6_droits_mesure.sql`](../../tests/performance/a6_droits_mesure.sql) | Droits pour lire les plans (administrateur, base d'essai) |
| [`a6_fraicheur_test.sql`](../../tests/validation/a6_fraicheur_test.sql) | Fraîcheur, étapes A à D |
| [`a6_echec_actualisation_test.sql`](../../tests/validation/a6_echec_actualisation_test.sql) | Échec d'une actualisation |
| [`a6_acces_refuse_test.sql`](../../tests/validation/a6_acces_refuse_test.sql) | Refus pour un compte métier |
| [`executer_a6.sh`](../../tests/validation/executer_a6.sh) | Tout, dans l'ordre |

Aucun script A6 ne supprime la vue. Les deux scripts d'Amine commencent par `DROP MATERIALIZED VIEW` : les garder pour une base d'essai.

**1. Une base d'essai chargée.** Il faut le schéma L1 et les données L2. Le chargement et l'environnement Docker ne sont pas encore dans `main` ; ils sont dans la branche `feat/Fiabilité&sécurité`. Depuis la racine du dépôt :

```powershell
git worktree add ../coop-environnement "origin/feat/Fiabilité&sécurité"
```

```powershell
cd ../coop-environnement/docker/integration
```

```powershell
powershell -ExecutionPolicy Bypass -File ./preparer_env.ps1
```

```powershell
$env:COMPOSE_PROJECT_NAME = 'coop-a6'; $env:ORACLE_PORT = '11641'; $env:APP_USER = 'COOP_A6'; $env:JOURNAL_LOCAL = './journal-a6'
```

```powershell
docker compose up -d --wait oracle
```

```powershell
docker compose exec oracle bash /projet/scripts/installation/installer.sh installer
```

**2. La démonstration A6**, depuis la racine d'une copie de `main` (environ 15 secondes) :

```powershell
docker exec coop-a6-oracle-1 mkdir -p /tmp/a6/sql /tmp/a6/tests
```

```powershell
docker cp sql/05_normalization coop-a6-oracle-1:/tmp/a6/sql/
```

```powershell
docker cp tests/validation coop-a6-oracle-1:/tmp/a6/tests/
```

```powershell
docker cp tests/performance coop-a6-oracle-1:/tmp/a6/tests/
```

```powershell
docker exec -w /tmp/a6/tests/performance -e ORACLE_PDB_SID=FREEPDB1 coop-a6-oracle-1 sqlplus -s / as sysdba "@a6_droits_mesure.sql" COOP_A6
```

```powershell
docker exec coop-a6-oracle-1 bash /tmp/a6/tests/validation/executer_a6.sh
```

Pour recommencer dans cette base d'essai, supprimer d'abord la vue à la main, avec le compte `COOP_A6` : `DROP MATERIALIZED VIEW MV_CA_SITE_MOIS;`.

**Preuves** (exécutions du 24/12/2026, heures en UTC ; chaque image a sa trace `.txt` de la même exécution)

| Preuve | Ce qu'elle montre |
|---|---|
| [A6_01](../preuves/a6/A6_01_calcul_direct.png) | Calcul direct : 26 lignes, plan, 2 480 lectures logiques |
| [A6_02](../preuves/a6/A6_02_creation_consultation.png) | Création, puis lecture : mêmes 26 lignes, 2 lectures logiques |
| [A6_03](../preuves/a6/A6_03_actualisation_egalite.png) | Égalité avant et après une actualisation, stockage |
| [A6_04](../preuves/a6/A6_04_mesures_repetees.png) | Dix exécutions et seuil calculé |
| [A6_05](../preuves/a6/A6_05_fraicheur.png) | Vue ancienne, actualisation, nettoyage |
| [A6_06](../preuves/a6/A6_06_echec_et_acces.png) | Échec sans perte ; six comptes refusés |
| [Contexte](../preuves/a6/A6_00_contexte.txt), [rejeu](../preuves/a6/A6_00_rejeu_scripts_amine.txt), [contrôle final](../preuves/a6/A6_07_verification_installation.txt) | Volumes et paramètres ; scripts d'Amine rejoués ; installation conforme après A6 |
| [Amine, avant](../preuves/amine/l5_07_vue_materialisee_avant.png), [Amine, après](../preuves/amine/l5_08_vue_materialisee_apres.png) | Mesures d'origine, sur le poste d'Amine |

`lancer.sh` et `acces.sh`, visibles dans les images, étaient de petits scripts locaux qui transmettent le mot de passe à SQL\*Plus et gardent la trace. `executer_a6.sh` les remplace.

## 9. Contributions et sources

| Qui | Quoi |
|---|---|
| Yasmine | Requête Q8, « meilleur site de chaque mois », et chargement des données |
| Amine | Vue `MV_CA_SITE_MOIS`, première mesure, première preuve d'égalité, seuil de deux consultations, règle d'une actualisation par nuit |
| Ahmed | Scripts A6, rejeu, mesures répétées, stockage, tests de fraîcheur, d'échec et d'accès, ce document |

Fichiers d'Amine repris à l'identique depuis `l5-performance`, commit [`5a7e679`](https://github.com/Razor291444/PlateformeDate_CooperativeAgricole/tree/5a7e67955aa0bec68d0ccb43eb961e7e3ae710b2) (créés par le commit `d8b74d7`) : [`07_vue_materialisee_avant.sql`](../../sql/07_performance/07_vue_materialisee_avant.sql), [`08_vue_materialisee_apres.sql`](../../sql/07_performance/08_vue_materialisee_apres.sql) et les deux captures ci-dessus. Son [passage L5](https://github.com/Razor291444/PlateformeDate_CooperativeAgricole/blob/5a7e67955aa0bec68d0ccb43eb961e7e3ae710b2/docs/rapport/passage_rapport_L5_performance.md) reste dans sa branche.

Trace de l'intervention et assistance IA : [journal du 24/12/2026](../journal/2026-12-24_A6_denormalisation.md).

## 10. Limites

- Mesures à une seule session, sur des postes de développement ; les durées varient d'une exécution à l'autre, les lectures logiques beaucoup moins.
- Actualisation nocturne proposée, pas programmée ; nombre réel de consultations inconnu.
- Oracle 26ai seulement ; rien n'a été testé sur 11g.
- Actualisation incrémentale (`REFRESH FAST`) non étudiée : elle demanderait des journaux sur les tables, donc un travail de plus à chaque écriture.
- Actualisation faite par le propriétaire, que C7 ne filtre pas ; un autre compte n'a pas été essayé.
- Amine et Ruben doivent encore relire ce document.
