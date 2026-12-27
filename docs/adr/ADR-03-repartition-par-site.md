# ADR-03 · Répartir les commandes selon le site du panier

**Statut :** Proposé, à relire avec Ruben · **Date :** 27/12/2026 (choix appliqué le 24/12) · **Auteur :** Mohamed-Amine (membre D)

## 1. Contexte

La coopérative vend des paniers sur trois sites, et le siège de Paris suit l'ensemble. Deux besoins s'opposent : chaque site doit continuer à lire ses commandes si un autre tombe, et le siège veut un total exact.

**Nos volumes [M1] :** 369 745 commandes, dont 169 685 à Angers (45,9 %), 81 766 à Laval (22,1 %) et 118 294 au Mans (32,0 %), pour 22 857 paniers et 20 537 fiches clients. **23 296 commandes (6,3 %) viennent d'un client rattaché à un autre site** [M5] : ranger les commandes ne suffit donc pas, il faut aussi décider où vont les clients.

**Contrainte imposée :** le sujet demande de fragmenter les données par site, avec plusieurs schémas, des liens et des vues globales. Il écarte donc A comme solution unique ; nous la gardons comme point de comparaison. Aucune contrainte propre au groupe 10 n'a été trouvée dans les documents reçus.

## 2. Options envisagées

- **A. Base centrale Oracle.** Tout est au siège, et les sites lisent à distance.
- **B. Un fragment Oracle par site (réalisée).** Chaque commande va sur le site de son panier. La fiche client complète reste au site d'origine ; les autres sites n'ont que son numéro et son site. Une vue globale réunit les trois sites.
- **C. Copie complète Oracle sur chaque site.** Les trois sites ont toutes les commandes et tous les clients.
- **D. Collection MongoDB répartie par numéro haché (essayée).** Trois serveurs se partagent les commandes à parts égales, sans tenir compte du site.

## 3. Critères

De −− à ++. L'astérisque signale une appréciation non mesurée.

| Critère | A · Centrale | B · Par site | C · Copie complète | D · MongoDB haché |
|---|---|---|---|---|
| Cohérence | ++ une seule copie * | + 0 différence avec la base d'origine (M1) ; copie datée | − trois copies à garder identiques * | + une seule copie par commande * |
| Disponibilité | −− tout s'arrête avec la base * | + 77,9 % des commandes lisibles sans Laval ; total refusé (M2) | ++ chaque site a tout * | − un tiers des commandes de chaque site perdu (M3) |
| Latence | − lecture à distance * | + lecture locale ; total sur trois sites * | ++ tout est local * | − trois serveurs lus pour un site (M4) |
| Volumétrie | ++ 369 745 lignes | + même total, réparti | −− 1 109 235 lignes (calcul) | ++ 33,3 / 33,3 / 33,4 % (M4) |
| Coût | ++ déjà en place | − liens et fragments à gérer * | −− synchronisation à écrire * | − cinq services à exploiter |
| Sécurité | + un seul endroit à protéger * | ++ noms au seul site d'origine, hors siège | −− tous les noms partout | + numéro de client sans nom |
| Chiffrement | À configurer | À configurer, liens compris | À configurer | À configurer |

## 4. Mesures

Poste d'Amine, 24 et 27/12/2026 : Oracle 26ai et MongoDB 8 sous Docker. A et C n'ont pas été mesurées.

- **M1. Reconstruction.** La vue globale rend 369 745 commandes, sans doublon ; la comparaison par `MINUS` donne 0 manquante et 0 en trop. Une commande de Laval insérée à Angers est refusée (`ORA-02291`) [P1].
- **M2. Panne de Laval** (compte verrouillé). Angers et Le Mans répondent, soit 287 979 commandes sur 369 745. La vue globale échoue en entier (`ORA-28000`), même si l'on demande seulement Angers. Après la reprise : 0 différence [P2].
- **M3. Arrêt d'un serveur MongoDB.** Sur 29 977 commandes, 19 782 restent lisibles (66,0 %), et seulement si l'on accepte une réponse incomplète [P3].
- **M4. Clé hachée.** Une commande se lit sur un serveur, mais les commandes de Laval en interrogent trois [P4].
- **M5. Clients de passage.** Une jointure entre commandes, paniers et clients compte 23 296 commandes passées sur un autre site que celui du client, soit 6,3 % [P5].

## 5. Décision

**Nous choisissons B**, parce que la panne d'un site laisse les deux autres travailler et que les noms des clients ne sont pas recopiés d'un site à l'autre. La base centrale reste la référence : elle enregistre les commandes, et les fragments en sont des copies de lecture.

## 6. Conséquences et risques

- **Facile :** lire les commandes d'un site, retirer un site sans toucher aux autres, contrôler la copie par comparaison.
- **Difficile :** le total du siège dépend des trois sites. Nous préférons une erreur à un total incomplet, qui semblerait juste. Parade : le siège peut interroger directement les sites encore ouverts.
- **Copie datée :** rien ne met les fragments à jour. Les scripts les suppriment et les recréent ; il faudrait les lancer chaque nuit.
- **Charge inégale :** Angers porte 45,9 % des commandes, deux fois plus que Laval.
- **Client de passage :** pour 6,3 % des commandes, le site ne connaît que le numéro du client. Il doit demander le nom au site d'origine.
- **Limite de l'essai :** les trois sites sont des schémas d'une même base. Le verrou simule une panne d'accès, pas une coupure réseau ni une perte de données.

**Réexamen (seuils proposés, non mesurés) :** si plus de 15 % des commandes viennent d'un client d'un autre site, nous reverrons l'emplacement des fiches. Si le total du siège est indisponible plus d'une heure par mois, nous ajouterons au siège une copie de nuit des commandes, sans les noms.

## 7. Volet RGPD

Les données sont fictives ; nous raisonnons comme pour un service réel.

- **Données concernées :** nom, prénom, courriel et téléphone dans la fiche ; numéro de client, panier, date et montant dans la commande. Le numéro est un pseudonyme : il permet de retrouver la personne.
- **Qui voit quoi :** le site d'origine et la base centrale ont la fiche complète. Les autres sites n'ont que le numéro et le site d'origine. Les exports vers MongoDB et Neo4j ne contiennent ni nom ni courriel.
- **Conservation :** aucune durée ni purge n'existe aujourd'hui. Proposition **à valider** : effacer la fiche trois ans après la dernière commande, par une purge mensuelle de la base centrale, puis recréer les fragments.
- **Effacement :** effacer d'abord dans la base centrale, puis relancer les scripts des fragments, qui repartent de zéro. Recréer aussi les collections MongoDB, vider le graphe Neo4j avant de le recharger (son script ajoute sans supprimer), et traiter les fichiers d'export, les CSV et l'historique Git. Aucune sauvegarde n'est organisée ; après une restauration, il faudra réappliquer les effacements. Cette procédure n'a pas été testée.
- **Localisation :** tout est aujourd'hui sur un poste local. En réel : fragments à Angers, Laval et au Mans, base centrale en France, aucun transfert hors de l'Union européenne.
- **Chiffrement :** ni les liens entre sites ni les fichiers ne sont chiffrés. Les deux sont nécessaires avant un usage réel.

## 8. Liens

- **Preuves** (`docs/preuves/amine/`) : P1 `l6_d4_01` à `l6_d4_04` · P2 `l6_d5_01_panne.png`, `l6_d5_02_reprise.png` · P3 `l6_d8_01_panne_shard.png` · P4 `l6_d6_01_repartition.png`, `l6_d6_02_requetes.png` · P5 `l8_adr03_clients_autre_site.png`
- **Scripts :** `sql/09_distribution/01` à `05` et `08`, `nosql/mongodb/01`, `02`, `03` et `05` · **Livrables :** L6, L8 · **Autres ADR :** ADR-01 (Oracle), ADR-02 (commandes groupées)
