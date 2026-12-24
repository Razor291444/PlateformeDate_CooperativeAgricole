#!/bin/bash
# installer_neo4j.sh  (Ahmed Moubarak LAHLYAL) : charge le graphe d'Amine (L7).
#   docker compose exec neo4j bash /projet/scripts/installation/installer_neo4j.sh
#
# Apres l'etape 26 d'installer.sh. Reutilise 01_charger_graphe.cypher, qui complete un
# graphe existant (MERGE) : pour ne rien melanger, la base doit etre vide. Sinon, refus.
# Le script d'Amine lit file:///...csv : les deux fichiers sont copies dans le dossier
# d'import du conteneur, puis retires.
set -euo pipefail
E=${ECHANGES:-/echanges} I=/var/lib/neo4j/import
cy() { cypher-shell --format plain "$@"; }

for f in paniers_graphe achats_graphe; do
  [ -s "$E/$f.csv" ] || { echo "REFUS : $E/$f.csv absent. Lancer d'abord l'installation Oracle, perimetre complet."; exit 1; }
  [ ! -e "$I/$f.csv" ] || { echo "REFUS : $I/$f.csv existe deja. Rien n'est modifie."; exit 3; }
done
n=$(cy 'MATCH (n) RETURN count(n)' | tail -1) || { echo "REFUS : Neo4j injoignable."; exit 1; }
[ "$n" = 0 ] || { echo "REFUS : la base contient deja $n noeuds. Rien n'est modifie."; exit 3; }

trap 'rm -f "$I/paniers_graphe.csv" "$I/achats_graphe.csv"' EXIT
cp "$E/paniers_graphe.csv" "$E/achats_graphe.csv" "$I/"
cy -f /projet/nosql/neo4j/01_charger_graphe.cypher
un() { cy "$1" | tail -1; }
lu="graphe achats $(un 'MATCH ()-[r:A_COMMANDE]->() RETURN count(r)') personnes $(un 'MATCH (c:Personne) RETURN count(c)') paniers $(un 'MATCH (p:Panier) RETURN count(p)')"
attendu=$(grep '^graphe' "$E/totaux.txt")
echo "Charge  : $lu"; echo "Attendu : $attendu"
[ "$lu" = "$attendu" ] || { echo "ECHEC : graphe different des totaux d'Oracle"; exit 1; }
echo "NEO4J : INSTALLATION TERMINEE."
