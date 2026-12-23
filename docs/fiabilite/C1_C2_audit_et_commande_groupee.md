# C1 et C2 : journal d'audit et commande groupée

Auteur : Ahmed Moubarak LAHLYAL (membre C). Périmètre : tâches C1 et C2 uniquement.

| Tâche | Livré | Scripts |
|---|---|---|
| C1 | Un trigger d'audit sur `COMMANDE`, démontré avec deux triggers métier de Ruben | `sql/06_transactions/01_c1_audit_commande.sql` |
| C2 | Le package `PKG_COMMANDE_GROUPEE`, qui crée un groupe entier ou rien | `sql/06_transactions/02_…` à `04_…` |

## 1. Prérequis

| Origine | Élément | Rôle |
|---|---|---|
| Ruben | `sql/01_schema/01_schema_oracle.sql` | 6 tables, contraintes et triggers `TRG_CMD_R08`, `TRG_CMD_CAPACITE`, `TRG_PANIER_GARDE` |
| Yasmine | `sql/02_loading/` et `loader/` | Chargement des quatre CSV |
| Base | Privilèges `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE TRIGGER`, `CREATE PROCEDURE` | Création des objets C1-C2 |

- **Oracle 11g** : exécuter `00_compat_11g.sql` **à la place** de `01_schema_oracle.sql`, jamais les deux.
- **Ordre** : installer C1-C2 **après** le chargement. Sinon, chaque commande historique produirait une ligne d'audit et les séquences partiraient de 1.
- **Triggers** : le chargement désactive `TRG_CMD_R08` et `TRG_CMD_CAPACITE`. L'installation s'arrête s'ils ne sont pas réactivés.

Aucun fichier de Ruben ou de Yasmine n'est modifié.

## 2. Exécution

Le plus simple est l'environnement [`docker/storage-data`](../../docker/storage-data/README.md), qui charge les données et lance ces scripts. Sans lui, utiliser le kit :

Depuis la racine du dépôt, avec le conteneur du kit (`oracle-bdd`) et un schéma dédié déjà chargé. SQL\*Plus demande le mot de passe.

```powershell
docker exec oracle-bdd mkdir -p /tmp/coop
docker cp sql oracle-bdd:/tmp/coop/
docker cp tests oracle-bdd:/tmp/coop/
docker exec -it -w /tmp/coop/sql/06_transactions oracle-bdd sqlplus UTILISATEUR@//localhost/FREEPDB1 '@00_installer_c1_c2.sql'
docker exec -it -w /tmp/coop/tests/validation oracle-bdd sqlplus UTILISATEUR@//localhost/FREEPDB1 '@c1_triggers_audit_demo.sql'
docker exec -it -w /tmp/coop/tests/validation oracle-bdd sqlplus UTILISATEUR@//localhost/FREEPDB1 '@c2_commande_groupee_test.sql'
```

Taper `EXIT` entre deux scripts. Un script de test s'arrête au premier écart avec un message `ECHEC` ; lancer alors `c1_c2_nettoyage.sql` avant de recommencer.

### Jeu d'essai et nettoyage

- Une ligne n'appartient au jeu d'essai que si son identifiant **et** son marqueur (libellé, nom ou courriel `test_c1c2`) correspondent exactement. Le nettoyage n'utilise aucune plage d'identifiants.
- Si un identifiant prévu est déjà pris par une donnée étrangère, le jeu d'essai est refusé (`ORA-20977`) et rien n'est modifié. **Ne pas supprimer cette donnée** : exécuter les tests dans un autre schéma.
- Un groupe n'est supprimé que si un test l'a inscrit dans la table temporaire d'essai `ESSAI_C1C2_GROUPE`, dans la transaction qui l'a créé. Tout autre groupe est conservé, même s'il devient vide. Le jeu d'essai crée cette table et le nettoyage la retire.
- Un nouveau test qui valide un groupe par `COMMIT` doit donc l'y inscrire.
- `c1_c2_nettoyage_test.sql` vérifie ces règles.

`00_installer_c1_c2.sql` appelle dans l'ordre :

1. `01_c1_audit_commande.sql` : table, séquence et trigger d'audit ;
2. `02_c2_sequences.sql` : séquences des groupes et des commandes ;
3. `03_c2_pkg_commande_groupee_spec.sql` : spécification du package ;
4. `04_c2_pkg_commande_groupee_body.sql` : corps du package ;
5. `05_verifier_c1_c2.sql` : compilation et activation.

Il peut être relancé : le journal existant est conservé. **Après un nouveau chargement, le relancer** pour réaligner les séquences.

## 3. C1 : triggers

### Qui a fait quoi

| Trigger | Auteur | Rôle dans C1 |
|---|---|---|
| `TRG_CMD_CAPACITE` | Ruben | Trigger métier réutilisé : refuse un dépassement de capacité (R12, `ORA-20003`) |
| `TRG_CMD_R08` | Ruben | Trigger métier réutilisé : refuse une commande postérieure au début du panier (`ORA-20001`) |
| `TRG_CMD_AUDIT` | Ahmed | Ajout : journalise `INSERT`, `UPDATE` et `DELETE` sur `COMMANDE` |

Aucune règle métier n'est réécrite dans un nouveau trigger. J'apporte le journal d'audit et les démonstrations des trois triggers.

### Contenu du journal `AUDIT_COMMANDE`

- Opération, date et heure avec fuseau, compte Oracle, et utilisateur applicatif si l'application renseigne `CLIENT_IDENTIFIER`.
- Identifiant de la commande, puis anciennes et nouvelles valeurs : statut, quantité, montant, panier, groupe, client source et date.
- Ni nom, ni courriel, ni téléphone : seul l'identifiant technique du client est conservé.
- Pas de clé étrangère vers `COMMANDE`, pour que la trace survive à une suppression.

### Comportement transactionnel

| Événement | Commande | Trace d'audit |
|---|---|---|
| `COMMIT` | Conservée | Conservée |
| `ROLLBACK` | Annulée | Annulée avec elle |
| Opération refusée par une règle | Non écrite | Aucune |

Le trigger n'a ni `COMMIT` ni transaction autonome. Le journal décrit donc exactement les changements validés. En contrepartie, il **ne trace pas les tentatives refusées ou annulées**.

## 4. C2 : commande groupée

### Appel

```sql
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_groupe NUMBER;
BEGIN
    v_lignes.EXTEND(2);
    v_lignes(1).id_client_source := 1;
    v_lignes(1).id_panier        := 100;  -- panier d'un premier site
    v_lignes(1).nb_places        := 2;
    v_lignes(2).id_client_source := 1;
    v_lignes(2).id_panier        := 200;  -- panier d'un autre site
    v_lignes(2).nb_places        := 1;

    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
    COMMIT;  -- décision de l'appelant
END;
/
```

Les identifiants de l'exemple sont à adapter. Un montant absent vaut `nb_places × prix_unitaire`. Une date absente vaut l'heure de la session. Le site est toujours celui du panier.

### Déroulement

1. Pose d'un point de sauvegarde.
2. Contrôle de chaque ligne et cumul des places demandées par panier.
3. Verrouillage des paniers par identifiant croissant, ordre prescrit par la règle R12 du modèle. L'attente est limitée à 10 secondes.
4. Sous verrou, contrôle de la capacité puis des dates.
5. Création du groupe et d'une commande `CONFIRMEE` par ligne.
6. À la moindre erreur, retour au point de sauvegarde et propagation de l'erreur.

Les triggers de Ruben restent actifs pendant les insertions. Ils appliquent les mêmes règles et protègent aussi les écritures qui ne passent pas par le package.

### Contrat transactionnel

| Cas | Effet |
|---|---|
| Succès | `p_id_groupe` est renseigné ; **l'appelant** fait `COMMIT` ou `ROLLBACK` |
| Échec | Groupe, commandes et traces de l'appel sont annulés ; les opérations antérieures de l'appelant sont intactes |
| Toujours | Ni `COMMIT`, ni `ROLLBACK` global, ni DDL dans la procédure |

### Erreurs

| Code | Cause |
|---|---|
| `-20100` | Aucune ligne demandée |
| `-20101` | Identifiant de client ou de panier absent ou invalide |
| `-20102` | Quantité invalide (R09) |
| `-20103` | Montant négatif, trop grand ou à plus de deux décimales (R07) |
| `-20104` / `-20105` | Client source / panier inexistant (R06) |
| `-20106` | Date postérieure au début du panier (R08) |
| `-20107` | Capacité dépassée (R12) |
| `-20108` | Panier verrouillé par une autre transaction ; réessayer |

### Identifiants

`SEQ_GROUPE` et `SEQ_COMMANDE` commencent après les identifiants chargés (2516 et 370100 avec le jeu fourni). `MAX` n'est lu qu'à l'installation ; le package n'utilise que `NEXTVAL`. La convention du chargement est respectée : `G00001` est stocké `1`. Des trous dans la numérotation sont normaux après un refus ou un `ROLLBACK`.

### Sur-réservations historiques

Les 31 paniers concernés restent inchangés : aucune commande supprimée, aucune capacité modifiée. Le package refuse toute place supplémentaire sur ces paniers (scénario H).

## 5. Résultats des tests

Exécutés le 23/12/2026 sur les données complètes (369 745 commandes valides), dans deux conteneurs isolés :

- **Oracle AI Database 26ai Free 23.26.4**, image du kit du cours `gvenzl/oracle-free:23-slim` ;
- **Oracle 11g XE 11.2.0.2**, image `gvenzl/oracle-xe:11-slim`.

Le volume de données du kit n'a pas été utilisé, pour préserver son contenu.

| Exigence | Scénario | Résultat observé sur 26ai et 11g |
|---|---|---|
| C1 | Insertion, modification, suppression tracées | 4 traces conformes, anciennes et nouvelles valeurs |
| C1 | Règle métier acceptée puis refusée | 3 places sur 3 acceptées ; `ORA-20003` et `ORA-20001` ensuite |
| C1 | `ROLLBACK` | 1 commande et 2 traces avant, 0 et 0 après |
| C2 A | Groupe sur trois sites | 1 groupe, 3 commandes, 3 traces |
| C2 B | Une ligne possible, une impossible | `-20107`, aucune écriture |
| C2 C | Panier ou client inexistant | `-20105` et `-20104`, aucune écriture |
| C2 D | Quantité, montant, date ou demande invalide | 8 refus, aucune écriture |
| C2 E | Même panier sur plusieurs lignes | 2 + 3 refusé, 2 + 2 accepté pour 4 places restantes |
| C2 F | Échec après une opération de l'appelant | Opération antérieure et sa trace intactes |
| C2 G | `ROLLBACK` après succès | Groupe, commandes et traces disparaissent |
| C2 H | 31 paniers en sur-réservation | 31 refus sur 31, places confirmées inchangées |
| C2 I | Erreur à la deuxième insertion | Groupe et première commande annulés |
| Nettoyage N1 | Données étrangères à identifiants élevés | 6 lignes sur 6 conservées ; 0 sur 6 avec l'ancien script |
| Nettoyage N2 | Panier étranger portant un identifiant du jeu | Jeu d'essai refusé, aucune donnée modifiée |
| Nettoyage N3 | Groupe étranger vide rejoint par une commande de test | Groupe étranger conservé, groupe du test retiré ; l'ancien script supprimait les deux |

**Correctif après revue :** la première version du nettoyage supprimait toute donnée d'identifiant supérieur ou égal à 9000000000000. C1 et C2 ont été relancés après la correction.

**Second correctif après revue :** la propriété des groupes était déduite de leurs commandes ; elle est maintenant établie par le registre (N3). Toute la suite a été relancée sur les deux versions : fichiers `correctif_n3_*.txt`.

Après chaque script, l'empreinte des tables est identique à celle de départ. Les séquences, elles, ont avancé.

Sorties complètes : [`docs/preuves/ahmed/`](../preuves/ahmed/). Ce sont des sorties SQL\*Plus en texte ; aucune capture d'écran n'a été produite.

Deux vérifications ponctuelles, sans sortie conservée :

- Le corps du package a été saboté volontairement (retour au point de sauvegarde retiré, puis cumul par panier retiré). Les tests ont échoué dans les deux cas, comme attendu.
- Un panier verrouillé par une autre session a bien produit `-20108` après 10 secondes, sur les deux versions.

## 6. Limites

- **Une base centrale, une session.** Un groupe couvrant plusieurs sites dans la même base ne prouve pas une transaction distribuée par liens.
- **Concurrence.** Les verrous sont en place, mais la démonstration à deux sessions relève de C4. Le contrôle suppose le niveau d'isolation par défaut, `READ COMMITTED`.
- **Montant.** Un montant fourni différent du tarif est accepté, car aucune règle du modèle ne l'interdit.
- **Journal.** Changer l'identifiant même d'une commande serait tracé sous l'ancien identifiant seulement.

## 7. Points à transmettre

**Ruben**

- `TRG_CMD_CAPACITE` refuse d'annuler une commande si le panier reste en sur-réservation après l'annulation. Constaté sur 9 des 31 paniers historiques, à la fin de la démonstration C1. Ce n'est pas bloquant pour C1-C2, donc non corrigé. Piste : ne contrôler la capacité que si l'opération augmente les places confirmées.
- Pour tester C1-C2 dans `ci-oracle.yml`, l'utilisateur `COOP_CI` aura besoin de `CREATE PROCEDURE`.

**Yasmine**

- Si `TRG_CMD_AUDIT` existe déjà lors d'un rechargement, le désactiver avant et le réactiver après, puis relancer `00_installer_c1_c2.sql`.
- Si `03_load_target.sql` s'arrête pendant l'insertion des commandes, `TRG_CMD_R08` et `TRG_CMD_CAPACITE` restent désactivés : les réactiver à la main.
- Sous Windows, Git peut extraire les CSV et les `.ctl` en CRLF. Chargés tels quels dans un conteneur Linux, ils ont donné 0 panier chargé, puis `ORA-01400` sur `SITE.ROLE`. `docker/storage-data` retire les retours chariot avant de charger ; un `.gitattributes` commun réglerait la cause.
