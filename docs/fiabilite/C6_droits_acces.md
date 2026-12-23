# C6 : rôles, privilèges et vues de restriction

**Responsable :** Ahmed Moubarak LAHLYAL, membre C (fiabilité et sécurité)

**État :** scripts écrits, puis installés et testés sur Oracle 26ai et 11g dans un schéma jetable. **Ils ne sont pas encore installés dans le schéma `COOP`** : l'installation complète relève de C8.

## 1. Qui voit quoi

Le sujet demande un rôle et une vue de restriction sans données personnelles inutiles. Le guide propose quatre profils : administration, agent de site, analyste et chargement. L'ADR-01 demande le moindre privilège.

| Profil | Voit | Ne voit pas | Peut agir |
|---|---|---|---|
| **Analyste** | Ventes agrégées et disponibilités, tous sites | Tout client, même sous forme d'identifiant ; le journal | Non |
| **Agent de site** | Commandes et paniers de son site, nom et prénom du client | Les autres sites, courriel, téléphone, journal | Non |
| **Opérateur** | Disponibilités, commandes et noms des clients, tous sites | Courriel, téléphone, journal | Seulement avec le package C2 |
| **Auditeur** | Journal d'audit | Clients, statistiques | Non |

**Pourquoi l'agent n'a pas le package.** `PKG_COMMANDE_GROUPEE` crée volontairement un groupe sur plusieurs sites. Un agent qui pourrait l'exécuter ne serait plus limité à son site. La réservation est donc confiée à un opérateur explicitement autorisé sur tous les sites.

**Profils non créés :**

- **Administration :** c'est le compte administrateur Oracle et le propriétaire du schéma. Ce ne sont pas des comptes métier.
- **Chargement :** les scripts de Yasmine s'exécutent avec le propriétaire du schéma et recréent des tables. Il n'existe pas de procédure d'import à confier à un compte limité. En créer une sortirait de C6.

## 2. Matrice des droits

`READ` sur 26ai, `SELECT` sur 11g (voir section 6). Les noms sont ceux du projet, `ROLE_COOP_*` ; la démonstration utilise `ROLE_C6_*`. Tous les droits sont reçus **par rôle**, sans droit de transmission. Aucun compte n'a de droit direct.

| Profil | Compte de démonstration | Rôle | Objet | Privilège | Périmètre des données | Justification | Tests |
|---|---|---|---|---|---|---|---|
| Analyste | `C6_ANALYSTE` | `ROLE_COOP_ANALYSTE` | `V_STAT_VENTES` | `READ` | Agrégats par site, catégorie et mois | Statistiques de vente | A, C |
| Analyste | `C6_ANALYSTE` | `ROLE_COOP_ANALYSTE` | `V_PANIER_DISPO` | `READ` | Paniers de tous les sites | Taux de remplissage | A, E |
| Agent de site | `C6_AGENT_ANGERS`, `C6_AGENT_LAVAL` | `ROLE_COOP_AGENT_SITE` | `V_COMMANDE_SITE` | `READ` | Commandes des paniers de son site | Remettre les paniers | C, D, E |
| Agent de site | `C6_AGENT_ANGERS`, `C6_AGENT_LAVAL` | `ROLE_COOP_AGENT_SITE` | `V_PANIER_SITE` | `READ` | Paniers de son site | Suivre son activité | D |
| Opérateur | `C6_OPERATEUR` | `ROLE_COOP_OPERATEUR` | `V_PANIER_DISPO` | `READ` | Paniers de tous les sites | Trouver une place | F |
| Opérateur | `C6_OPERATEUR` | `ROLE_COOP_OPERATEUR` | `V_CLIENT_OPERATEUR` | `READ` | Identifiant, nom, prénom et site d'origine | Retrouver le client à transmettre au package | A, C |
| Opérateur | `C6_OPERATEUR` | `ROLE_COOP_OPERATEUR` | `V_COMMANDE_OPERATEUR` | `READ` | Commandes de tous les sites, sans nom | Vérifier une réservation | F, H |
| Opérateur | `C6_OPERATEUR` | `ROLE_COOP_OPERATEUR` | `PKG_COMMANDE_GROUPEE` | `EXECUTE` | Réservation sur tous les sites | Seule écriture autorisée | F, G |
| Auditeur | `C6_AUDITEUR` | `ROLE_COOP_AUDITEUR` | `V_AUDIT_COMMANDE` | `READ` | Journal complet, sans nom ni coordonnées | Contrôle a posteriori | I |

**Privilège système :** `CREATE SESSION`, accordé à chacun des quatre rôles. C'est le seul.

**Droits absents :** aucun droit sur les tables, les séquences ou `COMPTE_SITE`, rien pour `PUBLIC`, aucun rôle imbriqué, aucun privilège `ANY`.

Le script `04_c6_verifier.sql` contient cette même matrice et la compare aux droits réels du dictionnaire Oracle. Il échoue si un droit manque ou est en trop, y compris pour `PUBLIC` ou un compte direct. Résultat sur les deux versions : **13 droits réels, 13 attendus, aucun écart** (9 sur des objets, 4 privilèges système).

## 3. Comment la restriction fonctionne

- **Par les colonnes.** Les rôles n'ont accès qu'aux vues. Une colonne absente d'une vue leur est donc inaccessible.
- **Par les lignes.** `V_COMMANDE_SITE` et `V_PANIER_SITE` filtrent sur le site du panier, selon la table `COMPTE_SITE`, que seul le propriétaire modifie. Le compte utilisé est `SESSION_USER`, fixé par Oracle à la connexion. L'utilisateur ne peut pas le changer. Un compte absent de `COMPTE_SITE` ne voit aucune ligne.
- **En lecture seule.** Toutes les vues sont `WITH READ ONLY` : même le propriétaire ne peut pas écrire par elles.
- **Par le package.** Il s'exécute avec les droits de son propriétaire. L'opérateur n'a besoin d'aucun droit sur les tables ou les séquences, et les règles C2 et C3 s'appliquent toujours. Le journal enregistre son compte réel, pas celui du propriétaire.

## 4. Installation

Ordre, après le schéma, le chargement, C1-C2 puis C3 :

| Étape | Script dans `sql/08_security/` | Compte |
|---|---|---|
| 1 | `01_c6_roles.sql ROLE_COOP` | Administrateur |
| 2 | `02_c6_vues.sql` | Propriétaire |
| 3 | `03_c6_privileges.sql ROLE_COOP` | Propriétaire |
| 4 | `05_c6_creer_compte.sql <COMPTE> <ROLE>`, une fois par personne | Administrateur |
| 5 | Pour un agent : `INSERT INTO COMPTE_SITE` | Propriétaire |
| 6 | `04_c6_verifier.sql COOP ROLE_COOP` | Administrateur |

Avec `docker/storage-data`, Oracle 26ai. Sur 11g, retirer `ORACLE_PDB_SID=FREEPDB1` et remplacer `oracle` par `oracle11g`.

```powershell
docker compose exec oracle bash -c 'ORACLE_PDB_SID=FREEPDB1 sqlplus -s / as sysdba @/projet/sql/08_security/01_c6_roles.sql ROLE_COOP </dev/null'
docker compose exec oracle bash /outils/executer_sql.sh sql/08_security/02_c6_vues.sql
docker compose exec oracle bash /outils/executer_sql.sh sql/08_security/03_c6_privileges.sql ROLE_COOP
docker compose exec oracle bash -c 'ORACLE_PDB_SID=FREEPDB1 sqlplus -s / as sysdba @/projet/sql/08_security/05_c6_creer_compte.sql AGENT_ANGERS ROLE_COOP_AGENT_SITE'
docker compose exec oracle bash -c 'ORACLE_PDB_SID=FREEPDB1 sqlplus -s / as sysdba @/projet/sql/08_security/04_c6_verifier.sql COOP ROLE_COOP </dev/null'
```

La quatrième commande demande le mot de passe deux fois, sans l'afficher. Pour un agent, le propriétaire ajoute son site : `INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('AGENT_ANGERS', 2);` puis `COMMIT;`.

- Les scripts 1 et 5 s'arrêtent sans rien créer si un nom est déjà pris : un rôle ou un compte Oracle est commun à toute la base.
- Les scripts 2 et 3 peuvent être relancés.

### Saisie du mot de passe

`05_c6_creer_compte.sql` utilise la commande `PASSWORD` de SQL\*Plus. Le mot de passe n'est jamais copié dans une variable `&`, une chaîne ou un bloc PL/SQL.

1. Le compte est créé verrouillé et sans mot de passe, avec son rôle.
2. `PASSWORD` demande le mot de passe et sa confirmation.
3. Si Oracle l'accepte, le compte est ouvert. Sinon il est supprimé et le script s'arrête en erreur.

Si la saisie est interrompue, il reste un compte verrouillé, sans mot de passe : le supprimer avant de recommencer.

**Caractères acceptés :** apostrophe, espace, accents, `€` et `& ; @ / \ $ % # ! ? * ( ) < > | ~ ^ - _ . , : [ ] { } = +` ainsi que l'accent grave. À la connexion avec SQL\*Plus, taper entre guillemets doubles un mot de passe qui contient un espace ou `@`.

**Non pris en charge :** le guillemet double, et plus de 30 octets sur 11g (un caractère accentué en compte deux).

**Correctif après revue.** La première version copiait la saisie dans le bloc avec `'&mdp'`. Trois défauts ont été reproduits sur les deux versions :

- une apostrophe faisait échouer le bloc ;
- `Aa1'||USER||'…` était **exécuté** : le compte recevait un autre mot de passe que celui saisi, sans message ;
- même sans caractère spécial, le mot de passe restait lisible dans `V$SQL` pour un administrateur.

Ces scripts ont été exécutés avec le préfixe `ROLE_C6` dans `COOP_C6`. La forme des commandes ci-dessus a été vérifiée avec le script 4 seulement, en lecture : il signale bien les 13 droits manquants sur `COOP`.

## 5. Tests

`tests/validation/c6/executer_c6.sh` crée un propriétaire jetable `COOP_C6`, quatre rôles `ROLE_C6_*` et cinq comptes. Chaque test ouvre une **vraie connexion** avec le compte concerné. Les mots de passe sont tirés au hasard à chaque installation et ne sortent pas du conteneur.

- **Refus exact.** Chaque refus exige un code Oracle précis. Pour le package, le message doit aussi citer l'objet refusé.
- **Témoin.** Le propriétaire exécute les lectures et les écritures métier refusées aux autres, avec succès. Un refus ne vient donc pas d'une faute de frappe.
- **Sans effet.** Le contenu, les droits et les objets de `COOP_C6` sont comparés avant et après chaque série de refus.

| Test | Attendu | Observé | Preuve |
|---|---|---|---|
| A. Lecture autorisée | Les vues du rôle répondent | Conforme | `C6_02` |
| B. Accès direct aux 8 tables | `ORA-00942` | Conforme pour les cinq comptes | `C6_03` |
| C. Données personnelles | Aucune colonne client pour l'analyste, ni courriel ni téléphone pour les autres | Conforme | `C6_02`, `C6_04` |
| D. Restriction par site | Angers ne voit qu'Angers, Laval que Laval, même en changeant d'identifiant ou de schéma courant | Conforme ; vues globales, journal et package refusés | `C6_04` |
| E. Écriture par un lecteur | `ORA-41900` sur 26ai, `ORA-01031` sur 11g | Conforme | `C6_06` |
| F. Package pour l'opérateur | Groupe sur trois sites accepté ; dépassement refusé par `ORA-20107` | Conforme | `C6_05` |
| G. Package pour les autres | `PLS-00201` | Conforme, avec le même appel que l'opérateur | `C6_06` |
| H. Écriture directe | `ORA-00942`, y compris pour l'opérateur | Conforme | `C6_06` |
| I. Journal d'audit | Lu par l'auditeur seul, modifiable par aucun compte métier | Conforme ; le compte `C6_OPERATEUR` y figure | `*_tests_c6.txt` |
| J. Administration | `ORA-01031` pour créer un objet ou un compte ; transmission de rôle refusée | Conforme | `C6_06` |
| K. Droits réels | 13 droits, liste exacte des objets accessibles, plus rien après `SET ROLE NONE` | Conforme | `C6_01`, `C6_03` |
| L. Création de compte | Caractères spéciaux acceptés tels quels ; refus sans compte restant ; aucun secret affiché ou conservé | Conforme, connexion et rôle vérifiés | `C6_08`, `*_correctif_mdp_*.txt` |

**Total : 228 contrôles réussis sur chaque version**, plus la comparaison de la matrice : 196 sur les droits et 32 sur les mots de passe pour 26ai, 195 et 33 pour 11g.

**Recherche des secrets.** Chaque mot de passe de test contient un jeton aléatoire unique. Il est recherché dans la sortie du script, `V$SQL`, l'audit Oracle de la dernière heure et les fichiers du test : aucun n'est retrouvé. Un texte témoin, lui, est bien retrouvé, ce qui prouve que la recherche fonctionne.

Les captures `C6_01` à `C6_07` et les fichiers `*_tests_c6.txt` datent d'avant ce correctif, qui ne change ni les rôles, ni les vues, ni les droits. Les mêmes tests ont été relancés après : fichiers `*_correctif_mdp_2_apres.txt`.

**Les tests savent échouer.** Trois droits abusifs ajoutés exprès sur 11g (`PUBLIC`, compte direct, privilège système) ont tous été signalés, par les tests et par la matrice. Sortie non conservée.

**Non-régression :** C1, C2, C3, N1 à N3, C4 et C5 relancés avec succès sur les deux versions, avant le correctif des mots de passe. Il ne touche aucun de leurs scripts.

```powershell
docker compose up -d --wait oracle
docker compose exec oracle bash /projet/tests/validation/c6/executer_c6.sh tout
docker compose exec oracle bash /projet/tests/validation/executer_non_regression.sh
docker compose exec oracle bash /projet/tests/concurrency/executer_c4.sh tout
docker compose exec oracle bash /projet/tests/validation/c5/executer_c5.sh tout
docker compose stop oracle
```

### Ce qui reste et ce qui est retiré

| À conserver pour le projet | Temporaire, retiré après les tests |
|---|---|
| Les cinq scripts de `sql/08_security/` et, une fois installés, les quatre rôles, les sept vues et `COMPTE_SITE` | `COOP_C6`, les rôles `ROLE_C6_*`, les cinq comptes `C6_*`, leurs données et leurs mots de passe |

Le nettoyage s'appuie sur un registre qui note le nom **et le numéro interne** de chaque compte et rôle créé. Un homonyme créé par quelqu'un d'autre n'est pas supprimé : vérifié sur 11g.

## 6. Limites

- **Oracle 11g : un lecteur peut verrouiller une table.** Le droit `SELECT` autorise `LOCK TABLE` sur une vue, ce qui peut bloquer les réservations. Constaté sur 11g. Sur 26ai, `READ` l'empêche. Il n'y a pas d'équivalent sur 11g.
- **Oracle 11g : guillemet double.** 11g l'accepte dans un mot de passe, alors que 26ai le refuse. Le compte est créé, mais SQL\*Plus ne permet pas de se connecter avec. Le script l'annonce avant la saisie, sans pouvoir le refuser, car il ne voit jamais le mot de passe.
- **Saisie au clavier.** Les tests répondent aux invites par un programme. La saisie manuelle dans un terminal n'a pas été testée.
- **Une vue ne protège que ce chemin d'accès.** Le propriétaire et les administrateurs voient tout. Un `GRANT` ajouté plus tard sur une table contournerait les vues : relancer `04_c6_verifier.sql` après tout changement.
- **Aucun profil n'annule une commande.** Il n'existe pas de procédure d'annulation métier (voir C5). Cette opération reste réservée au propriétaire du schéma.
- **L'opérateur est de confiance.** Il voit le nom de tous les clients et peut réserver pour n'importe lequel.
- **Les agrégats ne garantissent pas l'anonymat.** Une ligne de statistiques fondée sur une seule commande en révèle le montant, sans dire de qui.
- **Pas d'identifiant pseudonymisé.** L'ADR-01 l'évoque pour les analystes. Ils n'ont ici que des agrégats, ce qui est plus restrictif : les analyses par client ne leur sont pas possibles.
- **Compte supprimé :** retirer aussi sa ligne de `COMPTE_SITE`, sinon un futur compte du même nom hériterait du site.
- **Performances des vues** sur les 369 745 commandes : non mesurées.
- La protection supplémentaire (sécurité par ligne, masquage ou audit unifié) relève de C7.
