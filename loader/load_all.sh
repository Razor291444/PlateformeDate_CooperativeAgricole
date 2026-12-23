#!/usr/bin/env bash
# load_all.sh — Charge les 4 CSV dans les tables de staging via SQL*Loader.
# Usage : ./load_all.sh <user>/<pwd>@<service> /chemin/vers/data/raw
#
# Pré-requis :
#   - sqlplus et sqlldr dans le PATH
#   - Les tables STG_* déjà créées (01_create_staging.sql)
#   - Les fichiers .ctl dans le répertoire courant

set -euo pipefail

CONNECT="${1:?Usage: $0 user/pwd@service /chemin/data/raw}"
DATADIR="${2:?Deuxième argument: répertoire contenant les CSV}"

for f in fermes clients paniers commandes; do
    echo "=== Chargement ${f}.csv ==="
    sqlldr "$CONNECT" \
        control="${f}.ctl" \
        data="${DATADIR}/${f}.csv" \
        log="${f}.log" \
        bad="${f}.bad" \
        discard="${f}.dsc"
    echo "  -> OK (voir ${f}.log)"
done

echo "=== Vérification des comptages ==="
sqlplus -S "$CONNECT" <<'SQL'
SET PAGESIZE 50
SELECT 'STG_FERMES' AS table_name, COUNT(*) AS nb FROM STG_FERMES
UNION ALL
SELECT 'STG_CLIENTS',   COUNT(*) FROM STG_CLIENTS
UNION ALL
SELECT 'STG_PANIERS',   COUNT(*) FROM STG_PANIERS
UNION ALL
SELECT 'STG_COMMANDES', COUNT(*) FROM STG_COMMANDES;
SQL
