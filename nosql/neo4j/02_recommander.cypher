// D7 : paniers a partir du 24 decembre 2026, pris par des clients qui ont deja commande les memes paniers.
// Client de demonstration : celui qui a commande le plus de paniers differents.
MATCH (c:Personne)-[:A_COMMANDE]->(p:Panier)
WITH c, count(p) AS nb_paniers ORDER BY nb_paniers DESC, c.id LIMIT 1
MATCH (c)-[:A_COMMANDE]->(:Panier)<-[:A_COMMANDE]-(voisin:Personne)-[:A_COMMANDE]->(reco:Panier)
WHERE reco.debut >= localdatetime('2026-12-24T00:00:00') AND NOT (c)-[:A_COMMANDE]->(reco)
WITH c, nb_paniers, reco, count(DISTINCT voisin) AS clients_en_commun
ORDER BY clients_en_commun DESC, reco.id LIMIT 5
RETURN c.id AS client, nb_paniers, reco.libelle AS panier, reco.ville AS ville, toString(reco.debut) AS debut, clients_en_commun;