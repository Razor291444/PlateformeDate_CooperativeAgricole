# ADR-02 · Garantir les commandes groupées multi-sites « tout ou rien »

**Statut :** Proposé — à relire avec Ruben · **Date :** 24/12/2026 · **Auteur :** Ahmed Moubarak LAHLYAL (membre C)

## 1. Contexte

Un client peut réserver en une fois des paniers à Angers, Laval et Le Mans. Le groupe doit être accepté ou refusé en entier, sans nouvelle sur-réservation, même si deux opérateurs veulent la dernière place au même moment. L'[ADR-01](ADR-01-relationnelle.md) a choisi le moteur, Oracle. Cet ADR choisit le mécanisme de réservation.

**Nos volumes [P1] :** 369 745 commandes chargées, 22 857 paniers, 1 770 groupes sur au moins deux sites, et un pic de 4 405 commandes le 05/12/2026. Les fichiers reçus contiennent 31 paniers déjà sur-réservés. Nous les gardons comme anomalies de référence ; une nouvelle opération ne doit pas les aggraver.

**Contrainte imposée :** le sujet demande une opération groupée « tout ou rien » qui refuse la sur-réservation. Nous n'avons trouvé aucune autre contrainte propre au groupe 10 dans les documents reçus. Les sites sont réunis dans une seule base centrale : ce n'est pas une transaction distribuée.

## 2. Options envisagées

- **A. Verrous ordonnés (réalisée et testée).** Dans une transaction Oracle, verrouiller les paniers par identifiant croissant, relire les places, puis écrire tout le groupe.
- **B. Isolation `SERIALIZABLE` (étudiée).** Oracle signale un conflit par `ORA-08177` et l'application rejoue toute la transaction. Deux insertions de commandes distinctes ne suffisent pas à créer ce conflit : chaque réservation devrait aussi modifier la ligne du panier [O1].
- **C. Compteur de places (étudiée).** Augmenter un compteur dans `PANIER` par un `UPDATE` qui vérifie la capacité ; si aucune ligne n'est modifiée, tout le groupe est annulé. Oracle 26ai propose aussi des colonnes `RESERVABLE`, qui évitent de garder le verrou pendant la transaction [O2].

## 3. Critères

De −− à ++. L'astérisque signale une appréciation non mesurée.

| Critère | A · Verrous ordonnés | B · `SERIALIZABLE` | C · Compteur |
|---|---|---|---|
| Cohérence | ++ (5 places pour 5, M1) | + si le panier est modifié à chaque fois * | + si le compteur suit aussi les annulations * |
| Disponibilité | − base unique ; panier bloqué par une transaction ouverte (M2) | − base unique ; refus à rejouer pendant un pic * | − base unique ; verrou plus court avec `RESERVABLE` * |
| Latence | + sans conflit * ; sinon attente (10,0 s, M2) | + sans conflit * ; sinon tout est rejoué * | ++ aucune somme à recalculer * |
| Volumétrie | + somme par panier (2 266 lectures logiques, 3 avec index, M5) | + même somme * | ++ une ligne lue par panier * |
| Coût | ++ déjà en place | − reprise à écrire et à tester * | − migration et reprise des 31 anomalies * |
| Sécurité | ++ `EXECUTE` seul, tables fermées (M4) | + mêmes droits possibles * | + mêmes droits possibles * |
| Chiffrement | À configurer | À configurer | À configurer |
| Maintenance | + règle dans le package et un trigger * | − chaque application doit savoir rejouer * | − donnée dupliquée à surveiller * |

## 4. Mesures

Oracle 26ai (23.26.4), conteneur local, 23/12/2026. M1 à M3 : données synthétiques, comptes jetables. M4 : données du projet et paniers d'essai. M5 : poste d'Amine. Ce sont des tests fonctionnels à une ou deux sessions, pas des tests de charge. B et C n'ont pas été mesurées.

- **M1. Deux sessions pour la dernière place** (`executer_c4.sh tout`). Variante volontairement non protégée : 6 places confirmées pour 5. Package du projet : une réservation acceptée, l'autre refusée par `ORA-20107`, soit 5 pour 5 [P2].
- **M2. Verrou gardé par l'autre session.** Le code fixe `WAIT 10` ; la tentative mesurée a duré 10,0 s, puis `ORA-20108`, sans réservation partielle [P2].
- **M3. Erreur provoquée à la deuxième insertion** (`executer_c5.sh tout`). Un groupe, une commande et une trace étaient déjà écrits ; après l'erreur, le contenu est identique à celui d'avant. Une commande écrite plus tôt par l'appelant est conservée [P3].
- **M4. Base complète, comptes métier du projet** (`executer_c8.sh metier`). Le panier historique 530 a 75 places confirmées pour 72 : un groupe qui le contient est refusé en entier. Un groupe d'essai sur trois sites est accepté [P4].
- **M5. Somme des places d'un panier** (mesure d'Amine, branche `l5-performance`, non fusionnée ici) : lectures logiques (`Buffers`) : 2 266 avant l'index, 3 après ; temps du plan (`A-Time`) : 0,20 s avant, 0,01 s après. Ce n'est pas le temps total affiché par SQL\*Plus [P5].

## 5. Décision

**Nous choisissons A**, parce qu'elle garantit le « tout ou rien » et la capacité sans dupliquer de donnée ni demander à chaque application de rejouer ses transactions. Le package `PKG_COMMANDE_GROUPEE` suit ce contrat :

1. contrôler les clients, quantités et montants, et cumuler les places demandées par panier ;
2. verrouiller les paniers par identifiant croissant, 10 s au plus pour chacun, puis contrôler sous verrou la capacité et les dates ;
3. créer le groupe et ses commandes dans la transaction de l'appelant ;
4. en cas d'erreur, revenir au `SAVEPOINT` : seuls les effets de l'appel sont annulés, et l'erreur est transmise.

Le package ne valide jamais : le `COMMIT` revient à l'appelant. Les triggers contrôlent aussi les dates et la capacité des écritures directes. Un panier déjà sur-réservé ne peut que descendre.

## 6. Conséquences et risques

- **Facile :** une seule procédure à appeler, et rien à réparer après un refus.
- **Contention :** les réservations d'un même panier passent l'une après l'autre. Un appelant qui tarde à valider bloque les autres. Parade : aucune saisie entre l'appel et le `COMMIT`.
- **Attente :** le délai vaut par panier. Un groupe de quatre paniers pourrait donc attendre jusqu'à 40 s (calcul, non mesuré). Une écriture directe attend sans limite.
- **Après un refus :** terminer vite la transaction. Une session qui attendait déjà un verrou rendu par le `SAVEPOINT` attend encore cette fin [O3].
- **Interblocage (étudié, non testé) :** l'ordre commun l'évite entre deux appels. Deux appels dans une même transaction, ou une écriture directe sur plusieurs paniers, n'ont pas cette garantie.
- **Isolation :** le contrat suppose `READ COMMITTED`, le réglage par défaut. Un appel en `SERIALIZABLE` n'est pas testé et ne doit pas être utilisé.
- **Limite :** il n'existe pas de procédure pour annuler un groupe déjà validé.

**Réexamen (règle de gouvernance proposée, pas une mesure) :** si plus de 1 % des demandes d'une semaine finissent en `ORA-20108`, nous étudierons l'option C. Si chaque site reçoit sa propre base, cet ADR sera rouvert, car il faudra une transaction distribuée.

## 7. Volet RGPD

Les données sont fictives ; nous raisonnons comme pour un service réel.

- **Données concernées :** identifiant client, paniers, dates et montants. L'identifiant mène au nom, au courriel et au téléphone : c'est un pseudonyme, pas une donnée anonyme. Le journal garde aussi le compte de l'opérateur. Finalité : gérer les réservations et prouver leur intégrité ; base légale à confirmer avec le responsable de traitement.
- **Qui voit quoi :** le package ne reçoit que l'identifiant. L'opérateur voit nom et prénom, l'agent les commandes de son site, l'analyste des agrégats, l'auditeur le journal. Courriel et téléphone sont masqués aux comptes métier [P6].
- **Conservation :** aucune durée ni purge n'existe aujourd'hui. Proposition **à valider** : 12 mois pour le journal, afin de couvrir un cycle annuel et les litiges du pic de fin d'année. La durée des commandes reste à fixer.
- **Effacement :** aucune procédure n'existe. Il faudra effacer l'identité dans `CLIENT_SOURCE` et `PERSONNE`, et traiter le journal, qui survit exprès à la suppression d'une commande. Même traitement pour les copies : tables `STG_*`, CSV et historique Git, rejets, exports, vues matérialisées, fragments. Aucune sauvegarde n'est organisée ; il faudra réappliquer les effacements après une restauration.
- **Localisation :** base locale sous Docker ; CSV fictifs sur GitHub, dont le lieu d'hébergement n'est pas vérifié. Avec des données réelles : hébergement dans l'UE, transferts à examiner et aucun CSV dans Git.
- **Chiffrement :** ni le chiffrement des échanges ni celui des fichiers n'est configuré ou vérifié. Les deux sont à mettre en place avant un usage réel.

## 8. Liens

- **Preuves** (dans `docs/preuves/ahmed/`) : P1 [c8/oracle26ai_chargement_et_controles.txt](../preuves/ahmed/c8/oracle26ai_chargement_et_controles.txt) · P2 [c4/oracle26ai_correctif_comptes.txt](../preuves/ahmed/c4/oracle26ai_correctif_comptes.txt) · P3 [c5/oracle26ai_correctif_comptes.txt](../preuves/ahmed/c5/oracle26ai_correctif_comptes.txt) · P4 [c8/oracle26ai_tests_metier.txt](../preuves/ahmed/c8/oracle26ai_tests_metier.txt) · dernière relance de C4 et C5 : [c8/oracle26ai_non_regression.txt](../preuves/ahmed/c8/oracle26ai_non_regression.txt)
- **Autres preuves :** P5 [docs/preuves/amine/l5_05_places_avant.png](https://github.com/Razor291444/PlateformeDate_CooperativeAgricole/blob/5a7e67955aa0bec68d0ccb43eb961e7e3ae710b2/docs/preuves/amine/l5_05_places_avant.png) et [docs/preuves/amine/l5_06_places_apres.png](https://github.com/Razor291444/PlateformeDate_CooperativeAgricole/blob/5a7e67955aa0bec68d0ccb43eb961e7e3ae710b2/docs/preuves/amine/l5_06_places_apres.png), commit `5a7e67955aa0bec68d0ccb43eb961e7e3ae710b2` de la branche `l5-performance` · P6 [droits C6](../fiabilite/C6_droits_acces.md) et [masquage C7](../fiabilite/C7_securite_par_ligne.md)
- **Code :** [package](../../sql/06_transactions/04_c2_pkg_commande_groupee_body.sql) et [trigger de capacité](../../sql/06_transactions/06_c3_trg_cmd_capacite.sql) dans `sql/06_transactions/` · tests [C4](../../tests/concurrency/executer_c4.sh), [C5](../../tests/validation/c5/executer_c5.sh) et [C8](../../tests/integration/executer_c8.sh)
- **Documentation Oracle :** [O1](https://docs.oracle.com/en/database/oracle/oracle-database/26/cncpt/data-concurrency-and-consistency.html) isolation · [O2](https://docs.oracle.com/en/database/oracle/oracle-database/23/adfns/using-lock-free-reservation.html) réservation sans verrou · [O3](https://docs.oracle.com/en/database/oracle/oracle-database/23/sqlrf/ROLLBACK.html) `ROLLBACK`
- **Rapport :** livrables L4, L5 et L8 ; passages [C4](../fiabilite/passage_rapport_C4.md) et [C5](../fiabilite/passage_rapport_C5.md)
