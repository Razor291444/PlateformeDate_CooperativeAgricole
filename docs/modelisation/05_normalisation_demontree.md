# Normalisation démontrée : du fichier à plat à la 3NF (A5, L3)

**Résultat :** un fichier à plat réel de 369 745 commandes et 30 colonnes a été décomposé en six relations en 3NF, puis reconstruit à l'identique. Toutes les lignes et toutes les colonnes ont été comparées, dans les deux sens : 0 différence.

**BCNF :** démontrée pour cinq relations avec nos règles. `CLIENT_SOURCE` garde une exception, liée aux courriels présents : voir la [section 7](#7-analyse-bcnf). Rien n'a été changé dans le modèle du projet.

Ce document complète la [section 5 du modèle relationnel](02_modele_relationnel.md) de Ruben. Il ne traite pas de la vue matérialisée d'A6, une copie calculée pour le suivi commercial : voir [Dénormalisation mesurée](04_denormalisation_mesuree.md).

![Schéma explicatif : le fichier à plat et les six relations](05_decomposition_3nf.png)

*Schéma explicatif, et non une capture d'exécution.*

## 1. Le fichier à plat

**Grain :** une ligne par commande chargée, identifiée par `id_commande`. Chaque ligne recopie la description du client, de sa personne, du panier et de deux sites. Fichiers, dictionnaire, format et empreintes : [`data/processed/a5/`](../../data/processed/a5/README.md).

Trois choix de construction ([`a5_01_creer_vue_plate.sql`](../../sql/05_normalization/a5_01_creer_vue_plate.sql)) :

- **Deux rôles de `SITE`.** `client_site_*` est le site d'origine du client ; `panier_site_*` est celui du panier, donc de la commande. Ils diffèrent pour 23 296 commandes.
- **Jointures internes sans perte.** Toutes les clés étrangères suivies sont obligatoires. Un courriel absent ne gêne pas : la jointure passe par `id_personne`.
- **Groupe non joint.** `id_groupe` est facultatif et déjà dans `COMMANDE`. Joindre `GROUPE` ferait perdre les 362 142 commandes sans groupe.

## 2. Dépendances fonctionnelles

`X → Y` signifie : à une valeur de `X` correspond une seule valeur de `Y`. Des données peuvent réfuter une dépendance, jamais la prouver. Nous retenons donc seulement celles qu'une règle et une clé garantissent.

### Retenues

| N° | Dépendance | Garantie par |
|---|---|---|
| D1 | `id_commande` → date, quantité, montant, statut, `id_groupe`, `id_client_source`, `id_panier` | R06, `PK_COMMANDE` |
| D2 | `id_client_source` → nom, prénom, courriel source, téléphone, ville, inscription, `client_site_id`, `id_personne` | R02, `PK_CLIENT_SOURCE` |
| D3 | `id_personne` → courriel normalisé | R03, `PK_PERSONNE` |
| D4 | `id_panier` → libellé, catégorie, début, durée, capacité, prix, `panier_site_id` | R04, R05, `PK_PANIER` |
| D5 | `client_site_id` → nom, ville, rôle du site d'origine | R01, `PK_SITE` |
| D6 | `panier_site_id` → nom, ville, rôle du site du panier | R01, `PK_SITE` |

**Règle conditionnelle DC :** courriel normalisé → `id_personne`, **seulement si le courriel est présent** (R03, `UQ_PERS_EMAIL_NORM`). Un courriel absent n'identifie personne : les 34 clients sans courriel correspondent à 34 personnes différentes.

### Refusées, avec contre-exemples

| Dépendance fausse | Valeurs qui la contredisent |
|---|---:|
| Nom et prénom → `id_personne` | 2 000 |
| `id_personne` → `id_client_source` | 65 personnes ont deux clients sources |
| Courriel normalisé → attributs source du client | 65 |
| Courriel normalisé, absents compris → `id_personne` | 1 (`NULL`) |
| `id_groupe` → `id_client_source` | 9 |
| `id_groupe` → `panier_site_id` | 1 770 |

### Observées, mais non retenues

Ces dépendances tiennent sur tout le jeu, mais aucune règle ne les garantit :

- `id_panier`, quantité → montant (montant = quantité × prix unitaire) ;
- `client_site_id` → ville du client ;
- nom du site → identifiant du site : `SITE.nom` n'a pas de contrainte d'unicité ;
- libellé du panier → `id_panier` ;
- `id_groupe` → statut.

La première compte pour la 3NF : si « montant = quantité × prix » devenait une règle, le montant serait calculable et n'aurait plus sa place dans `COMMANDE`. Nous le gardons comme montant enregistré à la commande : une remise ou un changement de prix ne doit pas réécrire l'historique.

## 3. Clé et formes normales du fichier à plat

**Une seule clé : `id_commande`.**

- Elle suffit : D1 donne le client et le panier ; D2 et D4 donnent leurs attributs, la personne et les deux sites ; D3, D5 et D6 donnent le reste. Les 30 colonnes sont atteintes.
- Elle est indispensable : `id_commande` n'est à droite d'aucune dépendance. Toute clé doit donc la contenir.

**1NF : oui.** Chaque cellule contient une seule valeur.

**2NF : oui, mais cela ne règle rien.** La 2NF interdit qu'un attribut dépende d'une *partie* de la clé. Une clé d'une seule colonne n'a pas de partie : la condition est remplie d'office, alors que toutes les répétitions sont encore là.

**3NF : non.** La 3NF demande que, pour chaque dépendance `X → A`, `X` contienne une clé ou `A` appartienne à une clé. D2 à D6 ne respectent aucune des deux conditions. Ce sont des dépendances transitives, par exemple :

- `id_commande` → `id_panier` → `panier_libelle`
- `id_commande` → `id_client_source` → `id_personne` → courriel normalisé
- `id_commande` → `id_panier` → `panier_site_id` → nom du site

### Redondances mesurées

| Description | Valeurs différentes | Copies dans le fichier | Copies en moyenne |
|---|---:|---:|---:|
| Site du panier | 3 | 369 745 | 123 248 |
| Site d'origine du client | 3 | 369 745 | 123 248 |
| Panier | 22 857 | 369 745 | 16,2 |
| Client source | 20 537 | 369 745 | 18,0 |

Le fichier contient 11 092 350 valeurs ; les six relations en contiennent 3 369 120, soit 70 % de moins.

### Anomalies

| Anomalie | Exemple |
|---|---|
| **Modification** | Renommer « Site Angers » : 169 685 lignes à changer dans les colonnes du panier, plus 167 049 dans celles du client. En oublier une donne deux noms au même site. Après décomposition : une ligne. |
| **Insertion** | Un site sans commande n'a pas de place dans le fichier. C'est le cas réel du siège : il en est absent. |
| **Suppression** | *Exemple synthétique :* si un panier n'avait qu'une commande, la supprimer ferait disparaître le panier. Aucun panier du jeu n'est dans ce cas : le minimum est de deux commandes. |

## 4. Décomposition en 3NF

Chaque dépendance devient une relation dont la clé est son côté gauche. D5 et D6 décrivent la même chose, un site, dans deux rôles : une seule relation `SITE` suffit, référencée deux fois.

| Relation | Clé | Autres attributs | Pourquoi elle est en 3NF | Contraintes |
|---|---|---|---|---|
| `SITE` | `id_site` | nom, ville, rôle | Seul `id_site` détermine quelque chose. Le nom n'est pas une clé garantie. | `PK_SITE`, `CK_SITE_ROLE` |
| `PERSONNE` | `id_personne` | courriel normalisé, parrain | Le seul autre déterminant, le courriel présent, est lui-même unique. | `PK_PERSONNE`, `UQ_PERS_EMAIL_NORM`, `FK_PERS_PARRAIN` |
| `CLIENT_SOURCE` | `id_client_source` | attributs source, `id_site_origine`, `id_personne` | Le courriel normalisé et le nom du site, qui dépendent d'autres identifiants, sont partis dans `PERSONNE` et `SITE`. Voir la limite ci-dessous. | `PK_CLIENT_SOURCE`, `FK_CS_SITE`, `FK_CS_PERSONNE` |
| `PANIER` | `id_panier` | libellé, catégorie, début, durée, capacité, prix, `id_site` | Le nom du site est parti dans `SITE`. Aucun autre attribut n'en détermine un par règle. | `PK_PANIER`, `FK_PANIER_SITE` |
| `GROUPE` | `id_groupe` | aucun | Une seule colonne : aucune dépendance à violer. | `PK_GROUPE` |
| `COMMANDE` | `id_commande` | date, quantité, montant, statut, trois identifiants | Client, panier et groupe sont indépendants entre eux : aucun ne détermine un autre attribut de la commande par règle. | `PK_COMMANDE`, `FK_CMD_CLIENT`, `FK_CMD_PANIER`, `FK_CMD_GROUPE` |

**Limite dans `CLIENT_SOURCE`.** La 3NF tient pour les dépendances D1 à D6, valables sur toutes les lignes. La règle du courriel, elle, ne vaut que si le courriel est présent. Sur ces lignes, `email_source` détermine `id_personne` : c'est une redondance que ni la 3NF ni la BCNF n'accepteraient. La [section 7](#7-analyse-bcnf) l'analyse et propose une décomposition.

## 5. Sans perte : la justification

Séparer une relation en deux est sans perte si leurs colonnes communes sont une clé de l'une des deux. Le fichier est séparé en cinq étapes, chacune appuyée sur une clé :

| Étape | Relation détachée | Colonne commune | Dépendance utilisée |
|---:|---|---|---|
| 1 | Site d'origine | `client_site_id` | D5 |
| 2 | Site du panier | `panier_site_id` | D6 |
| 3 | `PERSONNE` | `id_personne` | D3 |
| 4 | `CLIENT_SOURCE` | `id_client_source` | D2 |
| 5 | `PANIER` | `id_panier` | D4 |

Il reste `COMMANDE`. Les étapes étant toutes sans perte, leur suite l'est aussi. Les deux relations de site sont ensuite réunies : un même identifiant y a la même description, ce que vérifie la création de la clé `A5_PK_SITE`.

`GROUPE` n'apporte aucune colonne : `id_groupe` reste dans `COMMANDE`. La relation garantit seulement que le groupe existe. À la reconstruction, elle demande une jointure externe, sinon les commandes sans groupe disparaîtraient.

## 6. Dépendances préservées

Chaque dépendance retenue se vérifie dans une seule table, sans jointure :

| Dépendance | Vérifiée dans | Par |
|---|---|---|
| D1 | `COMMANDE` | `PK_COMMANDE` |
| D2 | `CLIENT_SOURCE` | `PK_CLIENT_SOURCE` |
| D3 | `PERSONNE` | `PK_PERSONNE` |
| D4 | `PANIER` | `PK_PANIER` |
| D5, D6 | `SITE` | `PK_SITE` |
| DC, courriel présent | `PERSONNE` | `UQ_PERS_EMAIL_NORM`, qui accepte plusieurs `NULL` |

Trois règles sortent de ce cadre, car elles portent sur plusieurs tables :

- l'accord entre `email_source` et le courriel normalisé dépend du chargement ;
- la date de commande avant le début du panier (R08) est contrôlée par `TRG_CMD_R08` ;
- la capacité du panier (R12) est contrôlée par `TRG_CMD_CAPACITE`.

## 7. Analyse BCNF

Une relation est en BCNF si, pour toute dépendance non triviale `X → Y`, `X` contient une clé.

**Méthode.** Le script [`a5_bcnf.py`](../../tests/validation/a5_bcnf.py) essaie toutes les combinaisons d'attributs de chaque relation et calcule ce que chacune détermine, à partir des règles. C'est un **raisonnement sur les règles**, qui ne lit aucune donnée. Il distingue deux cas :

- **les règles sans condition**, D1 à D6, vraies pour toutes les lignes ;
- **la règle du courriel (R03)**, vraie seulement quand le courriel est présent. Un `NULL` ne détermine rien : 34 clients sans courriel mènent à 34 personnes. Sa présence ne crée donc pas, à elle seule, de violation.

| Relation | Clés candidates | Autres déterminants, d'après les règles | Conclusion |
|---|---|---|---|
| `SITE` | `id_site` | aucun ; l'unicité du nom n'est pas une règle | **BCNF démontrée** |
| `PERSONNE` | `id_personne` ; le courriel normalisé s'il est présent | aucun : le courriel présent est lui-même une clé | **BCNF démontrée**, dans les deux cas |
| `CLIENT_SOURCE` | `id_client_source` | `email_source` présent → `id_personne` | **Conclusion limitée.** BCNF pour les règles sans condition ; **violation sur les lignes avec courriel** |
| `PANIER` | `id_panier` | aucun ; l'unicité du libellé est seulement observée | **BCNF démontrée** |
| `GROUPE` | `id_groupe` | aucun : une seule colonne | **BCNF démontrée** |
| `COMMANDE` | `id_commande` | aucun, tant que le montant n'est pas calculé par une règle | **BCNF démontrée**, sous cette hypothèse |

« Démontrée » veut dire : pour les règles écrites dans le [modèle relationnel](02_modele_relationnel.md). Une règle de tarif, `id_panier` et quantité → montant, ferait perdre la BCNF et la 3NF à `COMMANDE`. Le jeu la vérifie, mais personne ne l'a posée comme règle : c'est un point à valider avec Ruben.

### La violation dans `CLIENT_SOURCE`

La normalisation est fixe : minuscules, sans espace au bord. Un même `email_source` donne donc toujours le même courriel normalisé, puis, par R03, la même personne. Or `email_source` n'est pas une clé : la règle permet à deux clients d'avoir exactement le même. `id_personne` serait alors écrit deux fois pour le même fait.

- La 3NF est touchée aussi sur ces lignes, car `id_personne` ne fait partie d'aucune clé.
- Dans ce jeu, la répétition n'existe pas encore : les 20 503 courriels source présents sont tous différents. Les 65 personnes ayant deux clients ont des variantes de majuscules ou d'espaces.

### Décomposition proposée, non appliquée

| Relation | Clé | Contenu |
|---|---|---|
| `CLIENT` | `id_client_source` | site d'origine et attributs source, dont `email_source`, sans `id_personne` |
| `COURRIEL` | `email_source` | `id_personne` |
| `SANS_COURRIEL` | `id_client_source` | `id_personne`, pour les seuls clients sans courriel |

- **Sans perte.** Avec courriel, la colonne commune `email_source` est la clé de `COURRIEL`. Sans courriel, `id_client_source` est la clé de `SANS_COURRIEL`. Les deux parties se réunissent ensuite.
- **Dépendances.** Toutes celles de `CLIENT_SOURCE` restent vérifiables par une clé : `id_client_source` → `id_personne` se déduit de `CLIENT` puis `COURRIEL`, ou se lit dans `SANS_COURRIEL`. En revanche, « un client est dans `SANS_COURRIEL` si et seulement si son courriel est absent » devient une règle entre deux tables, à programmer.
- **Données absentes.** Sans la troisième relation, les 34 clients sans courriel perdraient leur personne.
- **Identifiants sources.** `id_client_source` est conservé, et les commandes ne changent pas.
- **Reste hors de portée.** L'accord entre `email_source` et `PERSONNE.courriel_normalise` demande toujours deux tables.

**Essai sur les copies** ([`a5_07_bcnf_client.sql`](../../sql/05_normalization/a5_07_bcnf_client.sql)) : 20 537 clients, 20 503 courriels et 34 clients sans courriel. La reconstruction redonne `CLIENT_SOURCE` avec 0 différence dans les deux sens.

Le test [`a5_bcnf_test.sql`](../../tests/validation/a5_bcnf_test.sql) échoue dès qu'un contrôle échoue : nombre de lignes, identifiants distincts, neuf colonnes par `MINUS` dans les deux sens. Un test négatif, [`a5_bcnf_negatif_test.sh`](../../tests/validation/a5_bcnf_negatif_test.sh), le vérifie sur les copies, puis rétablit chaque donnée :

| Erreur introduite | Contrôles qui échouent |
|---|---|
| Un `nom_source` modifié | `MINUS`, dans les deux sens |
| Un client présent deux fois | Nombre de lignes, classement. `MINUS` seul ne le voit pas |
| Un client perdu | Nombre de lignes, identifiants, `MINUS`, classement |

À chaque fois : `ORA-20506`, code de sortie 1, puis succès une fois la donnée rétablie.

**Décision proposée : ne pas l'appliquer.** Elle ajouterait deux tables et une règle entre tables, pour une répétition absente du jeu. Elle toucherait aussi le chargement, les vues et la sécurité, qui utilisent `CLIENT_SOURCE.id_personne`. La consigne demande la 3NF **ou** la BCNF ; nous présentons donc une 3NF pour les règles valables sur toutes les lignes, avec cette exception déclarée.

## 8. Vérifications exécutées

Oracle AI Database 26ai Free 23.26.4, base neuve `coop-a5`, schéma `COOP_A5`, le 24/12/2026. Le CSV compressé a été **rechargé** avant les tests : ils portent sur le fichier, pas seulement sur la requête.

| Contrôle | Résultat |
|---|---|
| Lignes, `id_commande` distincts, `NULL` | 369 745, 369 745, 0 |
| Commandes multipliées par les jointures | 0 |
| Fichier relu et base, 30 colonnes, deux sens | 0 différence |
| Même comparaison après une erreur introduite exprès | 2 différences : le contrôle sait voir une erreur |
| Commandes sans groupe | 362 142 conservées |
| Commandes de clients sans courriel | 601 conservées |
| Dépendances retenues | 0 exception |
| Six clés primaires, une unique, six étrangères, sur les données décomposées | Toutes validées par Oracle |
| Décomposition BCNF d'essai de `CLIENT_SOURCE`, reconstruite | 20 537 clients, neuf colonnes, 0 différence dans les deux sens |
| Même test après trois erreurs introduites exprès dans les copies | Trois échecs, comme attendu |
| **Reconstruction : lignes, clés distinctes** | 369 745, 369 745 |
| **Fichier `MINUS` reconstruit, reconstruit `MINUS` fichier** | 0, 0 |
| Tables du projet avant et après | Identiques, 31 paniers sur-réservés compris |

`MINUS` élimine les doublons. Les nombres de lignes et de clés distinctes sont donc comparés aussi.

Toute la démonstration a aussi été rejouée sur une seconde installation : mêmes résultats et même empreinte stable.

### Fidélité au CSV brut

Le fichier à plat reproduit exactement les tables chargées, **pas toujours le CSV brut** :

| Étape | Courriels avec espace initial | Avec espace final |
|---|---:|---:|
| `data/raw/clients.csv` | 32 | 32 |
| `STG_CLIENTS`, après SQL\*Loader | **0** | 32 |
| `CLIENT_SOURCE.email_source` | 0 | 32 |
| Fichier à plat | 0 | 32 |

L'espace initial disparaît dans SQL\*Loader. L'option `OPTIONALLY ENCLOSED BY` de `loader/clients.ctl` retire les espaces placés avant une valeur sans guillemets ; un essai sans cette option les conserve. Cela concerne 32 clients et 274 lignes du fichier à plat. Nom, prénom, téléphone et ville sont identiques au brut.

Aucun rapprochement n'est faussé, car R03 retire de toute façon les espaces. Le CSV brut garde la valeur d'origine. Le chargement de Yasmine n'a pas été modifié ; le [dictionnaire du modèle](03_dictionnaire_donnees.md) décrit encore `email_source` comme le courriel « tel que fourni dans le CSV », à préciser avec Ruben et Yasmine.

## 9. Ce qui est reconstruit, et ce qui ne l'est pas

Un fichier de commandes ne contient que ce qu'une commande porte. Nous avons mesuré ce qui manque :

| Table | Lignes | Absentes du fichier à plat | Avec les compléments |
|---|---:|---:|---|
| `SITE` | 4 | **1, le siège** | Identique |
| `PERSONNE` | 20 472 | 0 | Identique |
| `CLIENT_SOURCE` | 20 537 | 0 | Identique |
| `PANIER` | 22 857 | 0 | Identique |
| `GROUPE` | 2 515 | 0 | Identique |
| `COMMANDE` | 369 745 | 0 | Identique |

- **Fichier à plat seul :** il se reconstruit exactement, mais ne redonne pas toute la base.
- **Fichier à plat et compléments :** ils redonnent les six tables, comparées dans les deux sens.
- **Parrainage :** `id_personne_parrain` n'est pas dans le fichier à plat. Il est vide pour toutes les personnes ; le complément `PERSONNE` le conserverait sinon.
- **Hors périmètre :** les 354 commandes rejetées au chargement, le journal d'audit et les droits d'accès.

Ces zéros décrivent ce jeu. Un nouveau client sans commande irait dans son complément, que l'export produit toujours.

## 10. Reproduire

**1. Une base d'essai installée.** Suivre la [section 8 du document A6](04_denormalisation_mesuree.md#8-reproduire), étape 1, avec ces valeurs :

```powershell
$env:COMPOSE_PROJECT_NAME = 'coop-a5'; $env:ORACLE_PORT = '11651'; $env:APP_USER = 'COOP_A5'; $env:JOURNAL_LOCAL = './journal-a5'
```

**2. La démonstration**, depuis la racine d'une copie de `main` (environ une minute et demie). Elle refuse de démarrer si un nom est déjà pris :

```powershell
docker exec coop-a5-oracle-1 mkdir -p /tmp/a5/sql /tmp/a5/tests
```

```powershell
docker cp sql/05_normalization coop-a5-oracle-1:/tmp/a5/sql/
```

```powershell
docker cp tests/validation coop-a5-oracle-1:/tmp/a5/tests/
```

```powershell
docker exec coop-a5-oracle-1 bash /tmp/a5/tests/validation/executer_a5.sh
```

Après une interruption :

```powershell
docker exec coop-a5-oracle-1 bash /tmp/a5/tests/validation/executer_a5.sh nettoyer
```

Les scénarios de propriété, dans un schéma d'essai seulement :

```powershell
docker exec coop-a5-oracle-1 bash /tmp/a5/tests/validation/a5_propriete_test.sh COOP_A5 B C D E
```

L'analyse BCNF et la comparaison au CSV brut, sans base, depuis la racine de `main` :

```powershell
python tests/validation/a5_bcnf.py
```

```powershell
python tests/validation/a5_courriel_brut.py
```

**3. Récupérer les fichiers générés**, dans un dossier à part pour les comparer :

```powershell
docker cp coop-a5-oracle-1:/tmp/a5/data/processed/a5 ./a5_regenere
```

Comparer `EMPREINTE_STABLE`. Les autres empreintes changent avec les numéros de personne.

| Script | Rôle |
|---|---|
| [`a5_00_demarrer.sql`](../../sql/05_normalization/a5_00_demarrer.sql), [`a5_inscrire.sql`](../../sql/05_normalization/a5_inscrire.sql), [`a5_98_controler.sql`](../../sql/05_normalization/a5_98_controler.sql) | Refus des collisions, registre, contrôle de propriété |
| [`a5_01_creer_vue_plate.sql`](../../sql/05_normalization/a5_01_creer_vue_plate.sql) | Définition de la relation à plat |
| [`a5_exporter.sh`](../../sql/05_normalization/a5_exporter.sh), [`a5_02`](../../sql/05_normalization/a5_02_exporter_plat.sql), [`a5_03`](../../sql/05_normalization/a5_03_exporter_complements.sql) | Fichier, extrait, compléments, empreintes |
| [`a5_04`](../../sql/05_normalization/a5_04_tables_relecture.sql), [`a5_relire.sh`](../../sql/05_normalization/a5_relire.sh) | Vérification des empreintes et rechargement |
| [`a5_05_decomposer.sql`](../../sql/05_normalization/a5_05_decomposer.sql) | Six projections, avec leurs clés |
| [`a5_06_reconstruire.sql`](../../sql/05_normalization/a5_06_reconstruire.sql) | Jointure inverse |
| [`a5_07_bcnf_client.sql`](../../sql/05_normalization/a5_07_bcnf_client.sql), [`a5_bcnf_test.sql`](../../tests/validation/a5_bcnf_test.sql), [`a5_bcnf_negatif_test.sh`](../../tests/validation/a5_bcnf_negatif_test.sh), [`a5_bcnf.py`](../../tests/validation/a5_bcnf.py) | Étude BCNF : essai sur les copies, test, test négatif, calcul |
| [`a5_99_nettoyer.sql`](../../sql/05_normalization/a5_99_nettoyer.sql) | Retire les objets de l'exécution dont l'identité est prouvée |
| [`a5_fichier_test.sql`](../../tests/validation/a5_fichier_test.sql), [`a5_dependances_test.sql`](../../tests/validation/a5_dependances_test.sql), [`a5_reconstruction_test.sql`](../../tests/validation/a5_reconstruction_test.sql), [`a5_etat.sql`](../../tests/validation/a5_etat.sql) | Tests |
| [`a5_courriel_test.sql`](../../tests/validation/a5_courriel_test.sql), [`a5_courriel_brut.py`](../../tests/validation/a5_courriel_brut.py) | Écart avec le CSV brut |
| [`a5_propriete_test.sh`](../../tests/validation/a5_propriete_test.sh) | Cinq scénarios de collision, d'interruption et de remplacement |
| [`executer_a5.sh`](../../tests/validation/executer_a5.sh) | Tout, dans l'ordre |

### Protection du nettoyage

Un nom, ou le préfixe `A5_`, ne prouve pas qu'un objet vient de l'essai.

1. **Avant de commencer**, tous les noms nécessaires sont vérifiés. Un seul déjà pris, et rien n'est créé.
2. **Un registre**, `A5_REGISTRE`, reçoit un jeton tiré au hasard, gardé aussi hors de la base. Le jeton est écrit par le `CREATE TABLE … AS SELECT` lui-même.
3. **Chaque création** est annoncée, puis inscrite avec son `OBJECT_ID`, sa date et, pour une vue, l'empreinte de son texte.
4. **Le nettoyage** compare ces trois éléments juste avant chaque suppression. Il conserve un objet remplacé et refuse un objet incertain, en gardant le registre.

| Scénario | Résultat observé |
|---|---|
| A. Démonstration normale | 18 objets et le registre retirés ; schéma identique avant et après |
| B. Table étrangère `A5_PANIER` | Démarrage refusé ; même objet, 3 lignes conservées |
| C. Registre étranger `A5_REGISTRE` | Démarrage et nettoyage refusés ; registre intact |
| D. Interruption (`KILL`) | Objets inscrits retirés. `A5_PANIER`, créée mais pas encore inscrite : conservée et signalée |
| E. Objet remplacé, recréé ou renommé | Nouvel objet conservé ; objet renommé conservé et signalé |

**L'`OBJECT_ID` seul ne suffit pas.** Les essais ont montré qu'Oracle peut redonner le même à une vue supprimée puis recréée. La date et le texte font alors la différence.

**Ce qui n'est pas garanti.** Une création Oracle est validée aussitôt : elle n'est pas atomique avec son inscription, ni la vérification avec la suppression. La date est à la seconde près. Le schéma d'essai doit donc servir à un seul travail à la fois.

## 11. Preuves

Exécutions du 24/12/2026, heures en UTC. Chaque image a sa trace `.txt` de la même exécution.

| Capture | Ce qu'elle montre |
|---|---|
| [A5_01](../preuves/a5/A5_01_fichier_plat_et_volume.png) | Création de la vue, export, volumes, empreinte stable |
| [A5_02](../preuves/a5/A5_02_dependances_et_redondances.png) | Dépendances retenues, refusées, observées ; redondances |
| [A5_03](../preuves/a5/A5_03_decomposition_3nf.png) | Six relations, tailles et clés validées |
| [A5_04](../preuves/a5/A5_04_reconstruction_sans_perte.png) | Reconstruction du fichier, puis des six tables |
| [A5_05](../preuves/a5/A5_05_cas_particuliers_et_bilan.png) | Cas particuliers, nettoyage, état final |
| [A5_07](../preuves/a5/A5_07_collisions_refusees.png) | Correctif : objet et registre étrangers préservés (B, C) |
| [A5_08](../preuves/a5/A5_08_interruptions.png) | Correctif : interruptions (D) ; voir aussi le [lanceur tué, puis `nettoyer`](../preuves/a5/A5_13_interruption_du_lanceur.txt) |
| [A5_09](../preuves/a5/A5_09_objets_remplaces.png) | Correctif : objets remplacés, recréés, renommés (E) |
| [A5_10](../preuves/a5/A5_10_demonstration_normale.png) | Correctif : démonstration normale (A). Pour l'essai BCNF, voir A5_14 : le test montré ici affichait la comparaison sans échouer en cas d'écart |
| [A5_14](../preuves/a5/A5_14_bcnf_assertions.png) | Essai BCNF avec assertions, tests négatifs, nettoyage et état final |
| [A5_11](../preuves/a5/A5_11_bcnf_theorie.png) | Analyse BCNF par calcul, sans données |
| [A5_12](../preuves/a5/A5_12_courriel_source.png) | Courriel source : écart avec le CSV brut, étape par étape |
| [Scénarios B à E, relancés](../preuves/a5/A5_15_propriete_apres_correctif_bcnf.txt) | Protection du nettoyage inchangée après l'ajout d'une vue |
| [Avant et relecture](../preuves/a5/A5_00_etat_avant_et_relecture.txt), [contrôle final](../preuves/a5/A5_06_verification_installation.txt) | État de départ et rechargement ; installation, droits et politiques conformes après A5 |

Les captures A5_01 à A5_05 datent de la première version : le nettoyage qu'elles montrent se fiait aux noms. Il est remplacé.

`lancer.sh`, `sh.sh` et `sh2.sh`, visibles dans les images, étaient de petits scripts locaux qui transmettent le mot de passe et gardent la trace. `executer_a5.sh` les remplace.

## 12. Contributions et limites

| Qui | Quoi |
|---|---|
| Ruben | Règles de gestion, modèle et schéma des six tables, première description de la relation à plat et des dépendances |
| Yasmine | Chargement des CSV, rejets, rapprochement des clients et des personnes |
| Ahmed | Fichier à plat, export, tests, justification détaillée, ce document |

- Ruben et Yasmine n'ont pas encore relu ce travail.
- La 3NF et la BCNF sont démontrées pour les règles écrites, avec l'exception de `CLIENT_SOURCE`. Une nouvelle règle, par exemple sur le montant, obligerait à revoir l'analyse.
- La décomposition BCNF de `CLIENT_SOURCE` est une proposition, essayée sur des copies et non appliquée.
- Tests faits sur Oracle 26ai seulement, avec un seul jeu de données.
- La vue à plat contient des données personnelles : aucun droit n'est donné dessus, et les scripts la retirent à la fin.

Trace de l'intervention et assistance IA : [journal du 24/12/2026](../journal/2026-12-24_A5_normalisation.md).
