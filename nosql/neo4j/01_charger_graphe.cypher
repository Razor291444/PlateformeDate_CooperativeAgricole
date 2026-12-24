// D7 : graphe (:Personne)-[:A_COMMANDE]->(:Panier). Relancable sans doublon.
CREATE CONSTRAINT personne_id IF NOT EXISTS FOR (p:Personne) REQUIRE p.id IS UNIQUE;
CREATE CONSTRAINT panier_id IF NOT EXISTS FOR (p:Panier) REQUIRE p.id IS UNIQUE;

LOAD CSV WITH HEADERS FROM 'file:///paniers_graphe.csv' AS l
CALL { WITH l
  MERGE (p:Panier {id: toInteger(l.id_panier)})
  SET p.libelle = l.libelle, p.categorie = l.categorie, p.ville = l.ville, p.debut = localdatetime(l.debut)
} IN TRANSACTIONS OF 5000 ROWS;

LOAD CSV WITH HEADERS FROM 'file:///achats_graphe.csv' AS l
CALL { WITH l
  MERGE (c:Personne {id: toInteger(l.id_personne)})
  WITH c, l
  MATCH (p:Panier {id: toInteger(l.id_panier)})
  MERGE (c)-[:A_COMMANDE]->(p)
} IN TRANSACTIONS OF 5000 ROWS;

MATCH (c:Personne) RETURN 'personnes' AS element, count(c) AS nombre
UNION ALL MATCH (p:Panier) RETURN 'paniers' AS element, count(p) AS nombre
UNION ALL MATCH ()-[r:A_COMMANDE]->() RETURN 'achats' AS element, count(r) AS nombre;