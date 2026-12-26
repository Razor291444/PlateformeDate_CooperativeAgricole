#!/bin/bash
# Dans le conteneur Oracle, avec le compte du projet :
#   bash /outils/executer_sql.sh tests/validation/xxx.sql   execute un script du depot
#   bash /outils/executer_sql.sh sql/xxx.sql PARAM         le meme, avec parametres
#   bash /outils/executer_sql.sh                            ouvre une session SQL*Plus
set -euo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
connexion="$APP_USER/$APP_USER_PASSWORD@//localhost/$SERVICE_BASE"

if [ $# -eq 0 ]; then
  exec sqlplus -L "$connexion"
fi
script="/projet/$1"
if [ ! -f "$script" ]; then
  echo "Script introuvable dans le depot : $1" >&2
  exit 1
fi
cd "$(dirname "$script")"     # les scripts s'appellent entre eux avec @@
shift
printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$APP_USER@//localhost/$SERVICE_BASE" "@$(basename "$script")" "$@"
