# C7 : sécurité par ligne et masquage des coordonnées

**Responsable :** Ahmed Moubarak LAHLYAL, membre C (fiabilité et sécurité)

**État :** scripts écrits, puis installés et testés sur Oracle 26ai dans un schéma jetable. **Ils ne sont pas encore installés dans `COOP`** : l'installation complète relève de C8.

## 1. Exigence et choix

Le sujet demande « au moins un mécanisme parmi la sécurité par ligne, le masquage et l'audit unifié, avec la preuve de ce que voit (et ne voit pas) chaque compte ».

| Mécanisme | Oracle 26ai du kit | Oracle 11g XE | Décision |
|---|---|---|---|
| Sécurité par ligne (VPD, `DBMS_RLS`) | Disponible | Absent : `ORA-00439` | **Retenu**, avec masquage de colonnes par le même mécanisme |
| Data Redaction (`DBMS_REDACT`) | Disponible | Absent | Non nécessaire : le VPD masque déjà les coordonnées |
| Audit unifié | Disponible | N'existe pas | Non retenu : il trace un accès, il ne l'empêche pas |

La disponibilité a été lue dans `V$OPTION` sur les deux bases. Aucun réglage global de la base n'est modifié.

## 2. Ce que C7 ajoute

| | Rôle | Limite |
|---|---|---|
| **C1**, journal d'audit | Garde la trace des modifications de commandes | N'empêche rien, ne trace pas les lectures |
| **C6**, rôles et vues | Chaque rôle passe par des vues limitées | Un droit donné par erreur sur une table contourne les vues |
| **C7**, sécurité par ligne | Oracle filtre la table elle-même, quel que soit le chemin | Ne s'applique ni au propriétaire ni aux administrateurs |

C'est donc une deuxième barrière : si C6 est mal configuré, C7 tient encore.

## 3. Contrat

| Politique | Table | Effet pour tout compte autre que le propriétaire |
|---|---|---|
| `C7_COMMANDE_SITE` | `COMMANDE` | Lecture et écriture limitées aux commandes des sites autorisés |
| `C7_PANIER_SITE` | `PANIER` | Écriture limitée aux paniers des sites autorisés. La lecture reste libre : ce sont des données de catalogue |
| `C7_CLIENT_CONTACT` | `CLIENT_SOURCE` | `EMAIL_SOURCE` et `TELEPHONE_SOURCE` rendus vides |
| `C7_PERSONNE_CONTACT` | `PERSONNE` | `COURRIEL_NORMALISE` rendu vide |

- **Identité.** Les règles utilisent `SESSION_USER`, fixé par Oracle à la connexion. L'utilisateur ne peut pas le changer.
- **Sites autorisés.** Ils viennent de `COMPTE_SITE`, la table de C6, gérée par le propriétaire seul. Un agent a une ligne. L'analyste et l'opérateur ont **une ligne par site**.
- **Refus par défaut.** Un compte absent de `COMPTE_SITE` ne voit aucune commande. C'est voulu pour l'auditeur, qui ne lit que le journal.
- **Matrice C6.** Elle ne change pas : mêmes 13 droits.

**Pourquoi une règle sur `PANIER`.** `TRG_PANIER_GARDE` refuse de baisser une capacité sous le nombre de places confirmées. Pour un compte qui ne voit pas les commandes d'un site, il compterait 0 place et laisserait passer la modification. La règle d'écriture évite ce cas : un compte ne peut modifier que les paniers dont il voit toutes les commandes.

## 4. Installation

Après C6, dans cet ordre :

| Étape | Script dans `sql/08_security/` | Compte |
|---|---|---|
| 1 | `10_c7_politiques.sql` : règles, sans effet immédiat | Propriétaire |
| 2 | Lignes `COMPTE_SITE` de l'analyste et de l'opérateur | Propriétaire |
| 3 | `11_c7_activer.sql COOP` | Administrateur |
| 4 | `12_c7_verifier.sql COOP` | Administrateur |

**L'étape 2 est indispensable.** Sans elle, l'analyste et l'opérateur ne voient plus rien et les réservations échouent :

```sql
INSERT INTO COMPTE_SITE (compte, id_site) SELECT 'OPERATEUR', id_site FROM SITE;
COMMIT;
```

Avec `docker/storage-data`, Oracle 26ai :

```powershell
docker compose exec oracle bash /outils/executer_sql.sh sql/08_security/10_c7_politiques.sql
docker compose exec oracle bash -c 'ORACLE_PDB_SID=FREEPDB1 sqlplus -s / as sysdba @/projet/sql/08_security/11_c7_activer.sql COOP </dev/null'
docker compose exec oracle bash -c 'ORACLE_PDB_SID=FREEPDB1 sqlplus -s / as sysdba @/projet/sql/08_security/12_c7_verifier.sql COOP </dev/null'
```

- **Droits nécessaires :** l'administrateur utilise `DBMS_RLS`. Ni le propriétaire ni les comptes métier ne reçoivent de droit nouveau.
- **Sans écrasement :** l'activation s'arrête si l'option manque ou si une politique du même nom existe.
- **Retour arrière :** `13_c7_desactiver.sql COOP` ne retire que les quatre politiques C7.
- **Vérification :** `12_c7_verifier.sql` échoue si une politique manque, diffère ou est en trop. Il affiche aussi le nombre de sites de chaque compte, pour repérer un oubli de l'étape 2.

## 5. Tests

`tests/validation/c7/executer_c7.sh` crée un propriétaire `COOP_C7`, quatre rôles et cinq comptes jetables, avec de vraies connexions. Il donne ensuite **exprès** des droits abusifs, comme le ferait une erreur d'administration : droits complets sur `COMMANDE` et exécution du package pour l'agent d'Angers, lecture de tables pour les autres.

| Exigence | Attendu | Observé sur 26ai | Preuve | Statut |
|---|---|---|---|---|
| A. Installation | 4 politiques actives, conformes | Conforme ; deuxième activation refusée | `C7_01` | Réussi |
| B. Accès autorisé | L'opérateur réserve sur trois sites ; l'agent écrit sur le sien | Conforme | `C7_02` | Réussi |
| B. Usage normal inchangé | Vues C6 identiques avant et après | Contenu identique pour les cinq comptes, 13 droits | `*_tests_c7.txt` | Réussi |
| C. Lecture restreinte | Angers : 1 commande sur 4 ; Laval : 2 ; auditeur : 0 | Conforme, malgré les droits abusifs | `C7_03` | Réussi |
| D. Effet propre à C7 | Même compte, mêmes droits, mêmes requêtes : résultat différent | 4 commandes et 2 courriels avant ; 1 et 0 après | `C7_04` | Réussi |
| E. Écriture hors périmètre | Aucune ligne touchée ou erreur, aucun effet | 0 ligne, `ORA-28115`, `ORA-01403` ou `ORA-20105` | `C7_03` | Réussi |
| E. Règles métier intactes | Capacité et garde du panier comptent juste | `ORA-20003`, `ORA-20005`, `ORA-20107` | `*_tests_c7.txt` | Réussi |
| F. Autres chemins | Vue, package, identifiant modifié, condition sur le courriel, retrait de la politique | Tous filtrés ou refusés | `*_tests_c7.txt` | Réussi |
| F. Panne de la fonction | Accès fermé, pas ouvert | `ORA-28110` | `*_tests_c7.txt` | Réussi |
| G. Nettoyage | Seuls les objets C7 sont retirés | Politique et comptes étrangers conservés, aucun compte C7 restant | `C7_05`, `oracle26ai_comptes_etrangers.txt` | Réussi |

**78 contrôles réussis**, plus la vérification des quatre politiques. Les mêmes écritures hors périmètre réussissaient **avant** l'activation : c'est donc bien C7 qui les arrête. Avec une règle volontairement fausse, 11 contrôles sur 23 du test de l'agent échouent (vérifié avant la version finale, sortie non conservée).

**À savoir sur les messages.** Oracle applique la règle d'écriture de `PANIER` aussi aux `SELECT … FOR UPDATE`. Un panier d'un autre site paraît donc inexistant : le package répond `ORA-20105 panier inexistant`, et une insertion directe échoue avec `ORA-01403` dans le trigger de capacité. L'opération est bien refusée, mais le message ne parle pas de sécurité. Un opérateur qui voit `ORA-20105` sur tous les paniers a probablement été oublié dans `COMPTE_SITE`.

**Non-régression sur 26ai :** C1, C2, C3, N1 à N3, C4, C5 et C6 relancés avec succès.

**Test C6 corrigé.** Pendant ce bilan, le test « arrêt brutal » de C6 a échoué une fois. Il croyait tuer SQL\*Plus avec `pkill`, absent des conteneurs, et ne réussissait que selon la vitesse. Il tue maintenant réellement le processus. Répété cinq fois par version, il confirme le résultat annoncé en C6. C6 a été relancé sur 26ai et 11g. Détail : `docs/preuves/ahmed/c6/correctif_test_arret_brutal.txt`.

```powershell
docker compose up -d --wait oracle
docker compose exec oracle bash /projet/tests/validation/c7/executer_c7.sh tout
docker compose exec oracle bash /projet/tests/validation/executer_non_regression.sh
docker compose exec oracle bash /projet/tests/outils/executer_c4_c5_c6.sh
docker compose stop oracle
```

### Ce qui reste et ce qui est retiré

| À conserver pour le projet | Temporaire, retiré après les tests |
|---|---|
| Les scripts `10` à `13` et, une fois installés, `PKG_C7_SECURITE` et les quatre politiques | `COOP_C7`, les rôles `ROLE_C7_*`, les comptes `C7_*`, leurs données et leurs politiques |

Aucune trace d'audit Oracle n'est créée ni supprimée par C7.

## 6. Limites

- **Oracle 11g XE : non disponible.** L'activation y est refusée sans rien changer. Sur 11g, seules les vues et les rôles de C6 protègent les données. C7 n'est pas validée sur cette version.
- **Propriétaire et administrateurs non filtrés.** `SYS` et tout compte ayant `EXEMPT ACCESS POLICY` voient tout ; le propriétaire aussi. Vérifié par test.
- **Noms et prénoms non masqués.** L'agent et l'opérateur en ont besoin. Un droit abusif sur `CLIENT_SOURCE` les montrerait donc à tout compte.
- **Tables non couvertes :** `GROUPE`, `AUDIT_COMMANDE` et `SITE`, ainsi que la lecture de `PANIER`. Un droit abusif sur le journal montrerait les identifiants de tous les sites.
- **Masquage en lecture seulement.** Un droit abusif `UPDATE` sur `CLIENT_SOURCE` permettrait d'écraser un courriel sans le lire. Non testé.
- **Copies non protégées.** Une vue matérialisée, un export ou un fragment par site (L5 et L6) n'héritent pas des politiques : les protéger séparément.
- **Performances :** l'effet du filtre sur les 369 745 commandes n'est pas mesuré.
