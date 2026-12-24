#!/bin/bash
# executer_a5.sh  (Ahmed Moubarak LAHLYAL) : toute la demonstration A5, dans l'ordre.
#
#   bash executer_a5.sh [dossier de sortie]     defaut : data/processed/a5
#
# Dans le conteneur Oracle d'une BASE D'ESSAI installee (L1 et L2), ou les dossiers
# sql/ et tests/ ont ete copies. Variables : APP_USER, APP_USER_PASSWORD, SERVICE_BASE.
#
# Genere les fichiers, les recharge, teste, decompose, reconstruit, puis retire ses
# objets et verifie que les tables du projet n'ont pas change. S'arrete au premier
# ecart, en laissant les objets A5 : a5_99_nettoyer.sql les retire.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
RACINE=$(cd "$(dirname "$0")/../.." && pwd)
SQL=$RACINE/sql/05_normalization TESTS=$RACINE/tests/validation
SORTIE=${1:-$RACINE/data/processed/a5}
P=${APP_USER:?}; P=${P^^}; : "${APP_USER_PASSWORD:?}" "${SERVICE_BASE:?}"

jouer() {   # jouer <dossier> @script [parametres]
  local sortie code dossier=$1; shift
  printf '\n%s> sqlplus %s@//localhost/%s %s\n' "${dossier#"$RACINE"/}" "$P" "$SERVICE_BASE" "$*"
  sortie=$(cd "$dossier" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$P@//localhost/$SERVICE_BASE" "$@" 2>&1); code=$?
  printf '%s\n' "$sortie"
  if [ $code != 0 ] || grep -qE '^(ORA|SP2|PLS)-|ECART' <<< "$sortie"; then echo "A5 : ARRET, $* (code $code)"; exit 1; fi
}
avant=$(jouer "$TESTS" @a5_etat.sql) || { echo "$avant"; exit 1; }
echo "$avant"
jouer "$SQL" @a5_01_creer_vue_plate.sql
printf '\nExport\n';    bash "$SQL/a5_exporter.sh" "$SORTIE" || { echo "A5 : ARRET, export"; exit 1; }
jouer "$SQL" @a5_04_tables_relecture.sql
printf '\nRelecture\n'; bash "$SQL/a5_relire.sh" "$SORTIE"   || { echo "A5 : ARRET, relecture"; exit 1; }
# Deux tests independants, en meme temps ; leurs sorties sont affichees dans l'ordre.
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
( jouer "$TESTS" @a5_fichier_test.sql )     > "$T/1" 2>&1 & a=$!
( jouer "$TESTS" @a5_dependances_test.sql ) > "$T/2" 2>&1 & b=$!
wait $a; ca=$?; wait $b; cb=$?; cat "$T/1" "$T/2"
[ $ca = 0 ] && [ $cb = 0 ] || exit 1
jouer "$SQL" @a5_05_decomposer.sql
jouer "$SQL" @a5_06_reconstruire.sql
jouer "$TESTS" @a5_reconstruction_test.sql
jouer "$SQL" @a5_99_nettoyer.sql "$P"
apres=$(jouer "$TESTS" @a5_etat.sql) || { echo "$apres"; exit 1; }
echo "$apres"
[ "$avant" = "$apres" ] || { echo "A5 : ARRET, l'etat du projet a change"; exit 1; }
printf '\nA5 : TOUT EST PASSE. Tables et objets du projet identiques avant et apres.\n'
