# Passage proposé pour le rapport : distribution (L6) et NoSQL (L7)

Les mesures sont faites sur Oracle 26ai, MongoDB 8 et Neo4j 5.26, avec 369 745 commandes et 22 857 paniers.

## L6. Distribution

**Fragmenter les commandes par site**

Chaque site a son schéma Oracle, avec ses paniers, ses commandes et ses clients. Le siège les lit par trois liens, réunis dans la vue `V_COMMANDE_GLOBALE`.

| Site | Commandes | Paniers | Fiches clients complètes |
|---|---:|---:|---:|
| Angers | 169 685 | 10 558 | 9 307 |
| Laval | 81 766 | 5 000 | 4 630 |
| Le Mans | 118 294 | 7 299 | 6 600 |
| **Total** | **369 745** | **22 857** | **20 537** |

La comparaison avec la base d'origine ne trouve aucune commande manquante, en trop ou en double. Une commande est rangée sur le site de son panier.

**Clients.** Environ 6 % des commandes viennent d'un client rattaché à un autre site. La fiche complète reste donc sur le site d'origine, et chaque site reçoit une copie réduite à l'identifiant et au site. Les commandes gardent une clé étrangère valide, sans recopier les noms ni les e-mails partout.

**Panne d'un site.** Nous avons verrouillé le compte de Laval. Angers et Le Mans répondent toujours. La vue globale échoue en entier (`ORA-28000`), même si l'on demande seulement Angers. Après déverrouillage, les 369 745 commandes sont retrouvées, avec 0 différence et sans rien recopier.

**Répartir les commandes dans MongoDB**

Le *sharding* répartit une collection entre plusieurs serveurs, selon une clé. Nous avons comparé trois clés sur trois serveurs.

| Clé | Serveur 1 | Serveur 2 | Serveur 3 | Serveurs lus pour une commande | Serveurs lus pour un site |
|---|---:|---:|---:|---:|---:|
| Site seul | 0 % | 100 % | 0 % | 1 | 1 |
| Site et numéro | 27,3 % | 45,3 % | 27,3 % | 3 | 3 |
| **Numéro haché (retenue)** | 33,3 % | 33,3 % | 33,4 % | 1 | 3 |

Nous retenons le numéro haché : la répartition est égale et la recherche d'une commande ne lit qu'un serveur. En contrepartie, lire toutes les commandes d'un site interroge les trois serveurs. Le site seul est écarté : avec trois valeurs, il a tout laissé sur un serveur. S'il ne lit jamais qu'un serveur, c'est parce que les deux autres sont vides. Ces pourcentages varient d'un chargement à l'autre (jusqu'à 54/46/0 % lors des essais d'Ahmed), mais trois valeurs ne donnent jamais plus de trois morceaux : la conclusion reste la même.

**Panne d'un serveur MongoDB.** Nous avons arrêté le serveur 3.

| Demande | Pendant la panne | Après la reprise |
|---|---|---|
| Commande 555 (serveur 2) | trouvée | trouvée |
| Commande 556 (serveur 3) | erreur après 5 s | trouvée |
| Commandes 1 à 30 000, réponse complète exigée | erreur après 5 s | 29 977 |
| Commandes 1 à 30 000, réponse partielle acceptée | 19 782, signalée incomplète | 29 977 |

**Classement CAP et PACELC**

CAP demande quoi faire pendant une coupure : refuser (cohérence, C) ou répondre quand même (disponibilité, A). PACELC ajoute le choix en temps normal : répondre vite (L) ou attendre une réponse sûre (C). La même lecture MongoDB peut refuser ou répondre selon son réglage : nous classons donc nos usages, pas les produits.

| Usage | Pendant une panne | En temps normal | Classement visé | Raison |
|---|---|---|---|---|
| Payer une commande (Oracle) | refuser | réponse sûre | PC/EC | vendre deux fois le même panier coûte plus cher que faire patienter |
| Total des ventes des trois sites (vue globale) | refuser | réponse sûre | PC/EC | un total sans Laval semble juste alors qu'il est faux |
| Catalogue (MongoDB) | répondre | réponse rapide | PA/EL | une fiche un peu ancienne reste utile, et Oracle revérifie les places au paiement |
| Recommandations (Neo4j) | répondre | réponse rapide | PA/EL | une suggestion ancienne ne cause aucun dommage |

**Limites.**

- Les trois sites sont des schémas d'une même base. Le verrou de compte simule une panne d'accès, pas une coupure réseau ni une perte de données.
- Chaque serveur MongoDB n'a qu'une copie, et Neo4j n'a qu'un serveur. Si celui qui héberge le catalogue ou le graphe tombe, il ne répond plus : le classement PA est un objectif, qui demanderait trois copies par serveur.
- Le refus du paiement pendant une panne est une règle choisie, pas un scénario testé.
- La taille des morceaux MongoDB est réduite à 4 Mo pour que la répartition soit visible sur ce volume.
- Les règles métier (stock, montants) sont contrôlées dans la base centrale, pas dans les schémas des sites.

## L7. Deux usages NoSQL

| Besoin | Moteur | Modèle | Volume | Résultat |
|---|---|---|---|---|
| Chercher un panier par catégorie, ville, prix et date | MongoDB | une fiche par panier, avec son site et ses places | 22 857 fiches | 37 paniers trouvés, comme dans Oracle |
| Proposer un panier pris par des clients proches | Neo4j | (Personne) -A_COMMANDE-> (Panier) | 20 472 personnes, 22 857 paniers, 340 340 achats | 5 paniers proposés au client le plus actif |

**Catalogue.** La fiche contient tout ce qu'affiche la recherche, donc aucune jointure n'est nécessaire. L'index sur la catégorie, la ville, la date et le prix fait passer les fiches lues de 22 857 à 37, pour le même résultat.

**Recommandation.** La requête suit un chemin : le client, ses paniers, les autres clients de ces paniers, puis leurs autres paniers à venir. Le graphe contient moins d'achats que de commandes : les 29 031 commandes annulées sont exclues, et 374 achats répétés sont fusionnés.

**Ce que ces moteurs n'apportent pas ici.** Oracle répond aux deux besoins sur ce volume, et sa recommandation prend moins d'une seconde. Nous ne prouvons donc pas de gain de vitesse. Le signal de recommandation est faible : 4 à 6 clients en commun, sur des données générées. Un nouveau client n'a aucun achat, donc aucune recommandation : il faudrait lui proposer les paniers populaires de sa ville.

**Fraîcheur et données personnelles.** Le catalogue et le graphe sont des copies, rechargées à la demande depuis Oracle, qui reste la référence. Les schémas des sites sont eux aussi des copies datées. Nous recommandons un rechargement chaque nuit, qui n'est pas programmé. Le catalogue ne contient aucune donnée client. Le graphe et les commandes MongoDB contiennent un numéro de personne, sans nom ni e-mail : ces données sont pseudonymisées, pas anonymes. Une demande d'effacement doit donc aussi être appliquée dans ces copies.

## Scripts et figures à citer

**Scripts :** `sql/09_distribution/01` à `07`, `nosql/mongodb/01` à `05`, `nosql/neo4j/01` et `02`, `docker/storage-data/compose.neo4j.yaml`.

**Figures** (dossier `docs/preuves/amine/`) :

| Figure | Fichier |
|---|---|
| Fragments par site | `l6_d4_01_temoins.png`, `l6_d4_02_contraintes.png`, `l6_d4_03_verification.png`, `l6_d4_04_clients.png` |
| Panne de Laval et reprise | `l6_d5_01_panne.png`, `l6_d5_02_reprise.png` |
| Trois clés MongoDB | `l6_d6_01_repartition.png`, `l6_d6_02_requetes.png` |
| Panne d'un serveur MongoDB et reprise | `l6_d8_01_panne_shard.png`, `l6_d8_02_reprise_shard.png` |
| Catalogue, recommandation, graphe | `l7_01_catalogue.png`, `l7_02_recommandation.png`, `l7_03_graphe.png` |
