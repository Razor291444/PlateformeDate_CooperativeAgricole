#!/bin/bash
# executer_mongodb.sh  (Ahmed Moubarak LAHLYAL) : relance les mesures d'Amine sur le
# cluster charge par mongo-charger, et compare MongoDB aux totaux calcules par Oracle.
#   docker compose exec mongos bash /projet/tests/integration/executer_mongodb.sh
#
# 03_mesurer_requetes.js cree un index ; 04_catalogue_recherche.js retire les index du
# catalogue, mesure, puis cree le sien. Aucun document n'est modifie.
set -uo pipefail
S=/projet/nosql/mongodb T=$(mktemp -d); trap 'rm -r "$T"' EXIT
ko=0
constat() { if [ "$2" = "$3" ]; then echo "OK    $1 : $2"; else ko=1; echo "ECART $1 : $2, attendu $3"; fi; }
js() { mongosh --quiet "$@"; }

echo "=== Totaux : chaque collection comparee a Oracle ==="
for c in cmd_site cmd_site_commande cmd_hache; do
  js --eval '
    db.getSiblingDB("coop").'$c'.aggregate([
      { $group: { _id: { s: "$id_site", t: "$statut" }, n: { $sum: 1 }, p: { $sum: "$nb_places" }, m: { $sum: "$montant" } } },
      { $sort: { "_id.s": 1, "_id.t": 1 } }
    ]).forEach(x => print(["commandes", x._id.s, x._id.t, x.n, x.p, Number(x.m.toString()).toFixed(2)].join(" ")))' > "$T/$c"
  constat "$c, lignes differentes d'Oracle (sites, statuts, places, montants)" "$(diff "$T/$c" <(grep '^commandes' /echanges/totaux.txt) | grep -c '^[<>]')" 0
done
js --eval '
  db.getSiblingDB("coop").catalogue_paniers.aggregate([
    { $group: { _id: "$site.id", n: { $sum: 1 }, c: { $sum: "$places.capacite" } } }, { $sort: { _id: 1 } }
  ]).forEach(x => print(["paniers", x._id, x.n, x.c].join(" ")))' > "$T/cat"
constat "catalogue_paniers, lignes differentes d'Oracle" "$(diff "$T/cat" <(grep '^paniers' /echanges/totaux.txt) | grep -c '^[<>]')" 0
constat "paniers sur-reserves (places restantes negatives)" "$(js --eval 'db.getSiblingDB("coop").catalogue_paniers.countDocuments({ "places.restantes": { $lt: 0 } })')" 31
constat "champs personnels (nom, prenom, courriel, telephone)" "$(js --eval '
  const cles = new Set();
  ["cmd_hache", "catalogue_paniers"].forEach(c => db.getSiblingDB("coop")[c].aggregate([{ $sample: { size: 2000 } }]).forEach(d => Object.keys(d).forEach(k => cles.add(k))));
  print([...cles].filter(k => /nom|mail|courriel|tel/i.test(k)).length)')" 0

echo; echo "=== 02_mesurer_repartition.js (Amine) ==="; js "$S/02_mesurer_repartition.js" | tee "$T/02"
constat "repartitions terminees" "$(grep -c 'Repartition terminee : oui' "$T/02")" 3
constat "collections de 369745 commandes" "$(grep -c ' : 369745 commandes$' "$T/02")" 3
echo; echo "=== 03_mesurer_requetes.js (Amine) ==="; js "$S/03_mesurer_requetes.js" | tee "$T/03"
constat "commande 555 trouvee une fois par collection" "$(grep -c 'Commande 555 .*, 1 resultat' "$T/03")" 3
constat "81766 commandes de Laval par collection" "$(grep -c ', 81766 resultat' "$T/03")" 3
echo; echo "=== 04_catalogue_recherche.js (Amine) ==="; js "$S/04_catalogue_recherche.js" | tee "$T/04"
constat "fiches lues sans puis avec index, meme resultat" "$(grep -oE '[0-9]+ fiches lues pour [0-9]+' "$T/04" | grep -oE '[0-9]+' | xargs)" "22857 37 37 37"
echo; [ $ko = 0 ] && echo "MONGODB : tout est passe." || { echo "MONGODB : ECHEC"; exit 1; }
