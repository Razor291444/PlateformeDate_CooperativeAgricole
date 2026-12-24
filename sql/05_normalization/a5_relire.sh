#!/bin/bash
# a5_relire.sh <dossier des CSV>  (Ahmed Moubarak LAHLYAL)
# A5 : recharge les fichiers publies dans A5_PLAT et A5_COMPL_* avec SQL*Loader. Les
# tests portent ainsi sur les fichiers eux-memes, pas seulement sur la vue.
# Decompresse a5_commandes_a_plat.csv.gz et verifie d'abord les empreintes.
set -euo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8 NLS_NUMERIC_CHARACTERS=., NLS_TIMESTAMP_FORMAT='YYYY-MM-DD HH24:MI:SS'
S=$(cd "${1:?dossier des CSV attendu}" && pwd)
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
gzip -dc "$S/a5_commandes_a_plat.csv.gz" > "$T/a5_commandes_a_plat.csv"
cp "$S"/a5_commandes_a_plat.csv.gz "$S"/a5_commandes_a_plat_extrait.csv "$S"/a5_complement_*.csv "$S/SHA256SUMS" "$T/"
cd "$T"; sha256sum -c SHA256SUMS
charger() {   # charger <fichier sans .csv> <table> : les colonnes viennent de l'en-tete
  { echo "OPTIONS (SKIP=1, ERRORS=0, ROWS=2000, BINDSIZE=20000000, READSIZE=20000000)"
    echo "LOAD DATA CHARACTERSET AL32UTF8 INFILE '$1.csv' INSERT INTO TABLE $2"
    echo "FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '\"' TRAILING NULLCOLS"
    echo "($(head -1 "$1.csv" | sed 's/,/ CHAR(400), /g') CHAR(400))"; } > "$1.ctl"
  printf '%s\n' "$APP_USER_PASSWORD" | TWO_TASK="//localhost/$SERVICE_BASE" sqlldr userid="${APP_USER^^}" \
      control="$1.ctl" log="$1.log" bad="$1.bad" silent=header,feedback > "$1.out" 2>&1 \
    || { cat "$1.out"; tail -25 "$1.log"; echo "ECHEC : $1"; exit 1; }
  local n; n=$(sed -n 's/^ *\([0-9]*\) Rows\{0,1\} successfully loaded.*/\1/p' "$1.log")
  [ "$n" = $(( $(wc -l < "$1.csv") - 1 )) ] && [ ! -s "$1.bad" ] || { echo "ECHEC : $1, $n lignes chargees"; exit 1; }
  echo "$2 : $n lignes relues"
}
charger a5_commandes_a_plat A5_PLAT
for t in site personne client_source panier groupe; do charger a5_complement_$t "A5_COMPL_${t^^}"; done
