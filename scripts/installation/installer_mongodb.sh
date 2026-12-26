#!/bin/bash
# installer_mongodb.sh  (Ahmed Moubarak LAHLYAL) : charge les exports Oracle dans le
# cluster MongoDB sharde (L6, L7). Lance par : docker compose run --rm mongo-charger
#
# Apres mongo-init et l'etape 26 d'installer.sh. Reutilise le script d'Amine
# 01_creer_collections.js, qui SUPPRIME ses trois collections avant de les recreer :
# il n'est donc lance que si la base "coop" est vide. Sinon, refus, rien n'est modifie.
# Les mesures d'Amine (02, 03, 04) sont des demonstrations : tests/integration/executer_mongodb.sh.
set -euo pipefail
HOTE=${MONGOS:-mongos:27017} E=${ECHANGES:-/echanges} S=/projet/nosql/mongodb
js() { mongosh --quiet --host "$HOTE" "$@"; }

for f in commandes catalogue; do
  [ -s "$E/$f.json" ] || { echo "REFUS : $E/$f.json absent. Lancer d'abord l'installation Oracle, perimetre complet."; exit 1; }
done
n=$(js --eval 'db.adminCommand({ listShards: 1 }).shards.length' 2>/dev/null) || { echo "REFUS : cluster injoignable. Lancer mongo-init."; exit 1; }
[ "$n" = 3 ] || { echo "REFUS : $n shard(s) au lieu de 3. Lancer mongo-init."; exit 1; }
presentes=$(js --eval 'db.getSiblingDB("coop").getCollectionNames().sort().join(", ")')
[ -z "$presentes" ] || { echo "REFUS : la base coop contient deja : $presentes. Rien n'est modifie."; exit 3; }

js "$S/01_creer_collections.js"
importer() {   # importer <collection> <fichier> <nombre attendu>
  local attendu; attendu=$(wc -l < "$2")
  mongoimport --quiet --host "$HOTE" --db coop --collection "$1" --file "$2" --numInsertionWorkers 4
  n=$(js --eval "db.getSiblingDB('coop').$1.countDocuments()")
  echo "$1 : $n documents, $attendu attendus"
  [ "$n" = "$attendu" ] || { echo "ECHEC : import incomplet de $1"; exit 1; }
}
for c in cmd_site cmd_site_commande cmd_hache; do importer $c "$E/commandes.json"; done
importer catalogue_paniers "$E/catalogue.json"

echo "Attente de la fin de la repartition (5 minutes au plus)"
js --eval '
  const noms = ["coop.cmd_site", "coop.cmd_site_commande", "coop.cmd_hache"];
  const limite = Date.now() + 300000;
  let reste = noms;
  while (reste.length && Date.now() < limite) {
    reste = noms.filter(c => !sh.balancerCollectionStatus(c).balancerCompliant);
    if (reste.length) sleep(3000);
  }
  if (reste.length) { print("ECHEC : repartition non terminee pour " + reste.join(", ")); quit(1); }
  print("Repartition terminee pour les trois collections.");'
echo "MONGODB : INSTALLATION TERMINEE."
