#!/bin/bash
# Cree le schema de Ruben et charge les CSV avec les scripts de Yasmine, sans les
# modifier. A lancer une fois par base : bash /outils/charger_donnees.sh
#
# Sous Windows, Git peut extraire les CSV et les .ctl en CRLF ; le retour chariot
# polluerait la derniere colonne. Les fichiers sont donc copies sans CR.
set -euo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
connexion="$APP_USER/$APP_USER_PASSWORD@//localhost/$SERVICE_BASE"
sql() { bash /outils/executer_sql.sh "$1" > "$travail/$(basename "$1").log" \
          || { tail -20 "$travail/$(basename "$1").log"; echo "ECHEC : $1" >&2; exit 1; }
        echo "OK : $1"; }
valeur() { printf 'SET HEADING OFF FEEDBACK OFF PAGESIZE 0\n%s\n' "$1" \
             | sqlplus -L -s "$connexion" | tr -d '[:space:]'; }

travail=$(mktemp -d)
trap 'rm -rf "$travail"' EXIT

if [ "$(valeur "SELECT COUNT(*) FROM user_tables WHERE table_name = 'COMMANDE';")" != 0 ]; then
  echo "Le schema $APP_USER contient deja la table COMMANDE : rien n'a ete fait." >&2
  exit 1
fi

# Oracle 11g : le DDL adapte REMPLACE celui de Ruben.
if [ "$SERVICE_BASE" = XE ]; then
  sql sql/02_loading/00_compat_11g.sql
else
  sql sql/01_schema/01_schema_oracle.sql
fi
sql sql/02_loading/01_create_staging.sql

cd "$travail"
for f in fermes clients paniers commandes; do
  tr -d '\r' < "/projet/loader/$f.ctl"   > "$f.ctl"
  tr -d '\r' < "/projet/data/raw/$f.csv" > "$f.csv"
  sqlldr userid="$connexion" control="$f.ctl" data="$f.csv" log="$f.log" bad="$f.bad" \
         silent=header,feedback > /dev/null \
    || { tail -20 "$f.log"; echo "ECHEC : chargement de $f.csv" >&2; exit 1; }
  echo "OK : $f.csv,$(grep -m1 'successfully loaded' "$f.log" | tr -s ' ')"
done

sql sql/02_loading/03_load_target.sql
echo "Commandes chargees : $(valeur 'SELECT COUNT(*) FROM commande;')"
actifs=$(valeur "SELECT COUNT(*) FROM user_triggers WHERE status = 'ENABLED'
  AND trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE', 'TRG_PANIER_GARDE');")
echo "Triggers metier actifs : $actifs/3"
[ "$actifs" = 3 ]
