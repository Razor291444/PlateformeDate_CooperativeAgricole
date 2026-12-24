#!/bin/bash
# a5_exporter.sh  (Ahmed Moubarak LAHLYAL) : genere le fichier a plat A5.
#
#   bash a5_exporter.sh <dossier de sortie>
#
# Dans le conteneur Oracle, apres a5_01_creer_vue_plate.sql. Variables attendues :
# APP_USER, APP_USER_PASSWORD, SERVICE_BASE. Lecture seule dans la base.
# Produit : a5_commandes_a_plat.csv, sa version .gz, un extrait, cinq complements
# (ce que les commandes ne portent pas) et SHA256SUMS.
#
# id_personne est attribue pendant le chargement, sans ordre fixe : il change d'une
# installation a l'autre, donc l'empreinte du fichier aussi. EMPREINTE_STABLE est
# calculee sans cette colonne (la 14e) : elle doit etre la meme partout.
set -euo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8 LC_ALL=C
ICI=$(cd "$(dirname "$0")" && pwd)
S=${1:?dossier de sortie attendu}; mkdir -p "$S"; S=$(cd "$S" && pwd)
: "${APP_USER:?}" "${APP_USER_PASSWORD:?}" "${SERVICE_BASE:?}"
sql() {   # mot de passe par l'entree standard, jamais sur la ligne de commande
  ( cd "$ICI" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "${APP_USER^^}@//localhost/$SERVICE_BASE" "$@" )
}
P=a5_commandes_a_plat
sql @a5_02_exporter_plat.sql "$S/$P.csv" COMPLET & a=$!
sql @a5_02_exporter_plat.sql "$S/${P}_extrait.csv" EXTRAIT & b=$!
sql @a5_03_exporter_complements.sql "$S" & c=$!
for p in $a $b $c; do wait $p || { echo "ECHEC de l'export" >&2; exit 1; }; done
cd "$S"
if grep -lE '^(ORA|SP2)-[0-9]+' ./*.csv; then echo "ECHEC : message d'erreur dans un fichier" >&2; exit 1; fi
gzip -9 -n -c $P.csv > $P.csv.gz & a=$!    # -n : ni nom ni date dans l'archive
C='("([^"]|"")*"|[^,"]*),'                 # un champ CSV et sa virgule
sed -E "s/^(($C){13})$C/\\1/" $P.csv | sha256sum | sed "s/-\$/$P.csv sans id_personne/" > EMPREINTE_STABLE
wait $a
sha256sum $P.csv $P.csv.gz ${P}_extrait.csv a5_complement_*.csv > SHA256SUMS
for f in $P.csv ${P}_extrait.csv a5_complement_*.csv; do
  printf '%-36s %8d lignes de donnees %12d octets\n' "$f" $(( $(wc -l < "$f") - 1 )) "$(stat -c %s "$f")"
done
printf '%-36s %27s %12d octets\n' "$P.csv.gz" "" "$(stat -c %s $P.csv.gz)"
cat EMPREINTE_STABLE
