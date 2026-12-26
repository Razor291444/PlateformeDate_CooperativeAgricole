#!/bin/bash
# executer_neo4j.sh  (Ahmed Moubarak LAHLYAL) : graphe et recommandation d'Amine, compares
# aux valeurs calculees par Oracle. Lecture seule.
#   docker compose exec neo4j bash /projet/tests/integration/executer_neo4j.sh
set -uo pipefail
ko=0
constat() { if [ "$2" = "$3" ]; then echo "OK    $1 : $2"; else ko=1; echo "ECART $1 : $2, attendu $3"; fi; }
cy() { cypher-shell --format plain "$@"; }
un() { cy "$1" | tail -1 | tr -d '"'; }
T=/echanges/totaux.txt
read -r _ _ achats _ personnes _ paniers < <(grep '^graphe' $T)

echo "=== Graphe compare a Oracle ==="
constat "personnes" "$(un 'MATCH (c:Personne) RETURN count(c)')" "$personnes"
constat "paniers" "$(un 'MATCH (p:Panier) RETURN count(p)')" "$paniers"
constat "achats" "$(un 'MATCH ()-[r:A_COMMANDE]->() RETURN count(r)')" "$achats"
constat "achats en double" "$(un 'MATCH (c:Personne)-[r:A_COMMANDE]->(p:Panier) WITH c, p, count(r) AS n WHERE n > 1 RETURN count(*)')" 0
constat "proprietes d'une personne : un numero, aucune coordonnee" "$(un 'MATCH (c:Personne) UNWIND keys(c) AS k RETURN reduce(s = "", x IN collect(DISTINCT k) | s + x)')" id
constat "contraintes d'unicite" "$(un 'SHOW CONSTRAINTS YIELD type WHERE type = "UNIQUENESS" RETURN count(*)')" 2

echo; echo "=== 02_recommander.cypher (Amine) ==="
r=$(cy -f /projet/nosql/neo4j/02_recommander.cypher); echo "$r"
echo; echo "=== Meme question, reponse d'Oracle ==="; grep '^reco' $T | sed 's/^reco //'
constat "recommandations" "$(tail -n +2 <<< "$r" | grep -c .)" 5
constat "lignes differentes entre Neo4j et Oracle" "$(diff <(tail -n +2 <<< "$r" | tr -d '"' | sed 's/, */,/g') <(grep '^reco' $T | sed 's/^reco //') | grep -c '^[<>]')" 0
echo; [ $ko = 0 ] && echo "NEO4J : tout est passe." || { echo "NEO4J : ECHEC"; exit 1; }
