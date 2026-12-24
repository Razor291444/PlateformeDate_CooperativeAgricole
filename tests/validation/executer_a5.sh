#!/bin/bash
# executer_a5.sh  (Ahmed Moubarak LAHLYAL) : toute la demonstration A5, dans l'ordre.
#
#   bash executer_a5.sh [dossier de sortie]     defaut : data/processed/a5
#   bash executer_a5.sh nettoyer                apres une interruption
#
# Dans le conteneur Oracle d'une BASE D'ESSAI installee (L1 et L2), ou les dossiers
# sql/ et tests/ ont ete copies. Variables : APP_USER, APP_USER_PASSWORD, SERVICE_BASE.
#
# Refuse de commencer si un nom necessaire est deja pris. Genere les fichiers, les
# recharge, teste, decompose, reconstruit, puis retire SES objets et verifie que le
# schema est revenu a son etat initial. S'arrete au premier ecart, sans rien retirer.
#
# Propriete : un jeton au hasard est garde dans JETON_A5 (defaut /tmp/a5_jeton_<schema>),
# hors de la base, et dans le registre A5_REGISTRE. Voir a5_99_nettoyer.sql.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
RACINE=$(cd "$(dirname "$0")/../.." && pwd)
SQL=$RACINE/sql/05_normalization TESTS=$RACINE/tests/validation
P=${APP_USER:?}; P=${P^^}; : "${APP_USER_PASSWORD:?}" "${SERVICE_BASE:?}"
FICHIER_JETON=${JETON_A5:-/tmp/a5_jeton_$P}

jouer() {   # jouer <dossier> @script [parametres] ; le jeton n'est pas affiche
  local sortie code dossier=$1; shift
  printf '\n%s> sqlplus %s@//localhost/%s %s\n' "${dossier#"$RACINE"/}" "$P" "$SERVICE_BASE" "$(sed "s/${JETON:-aucun}/<jeton>/g" <<< "$*")"
  sortie=$(cd "$dossier" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$P@//localhost/$SERVICE_BASE" "$@" 2>&1); code=$?
  sed "s/${JETON:-aucun}/<jeton>/g" <<< "$sortie"
  if [ $code != 0 ] || grep -qE '^(ORA|SP2|PLS)-|ECART' <<< "$sortie"; then echo "A5 : ARRET, ${1} (code $code)"; exit 1; fi
}
nettoyer() { jouer "$SQL" @a5_99_nettoyer.sql "$P" "$JETON"; rm -f "$FICHIER_JETON"; }

if [ "${1:-}" = nettoyer ]; then
  [ -s "$FICHIER_JETON" ] || { echo "REFUS : pas de jeton dans $FICHIER_JETON, donc aucune preuve. Rien n'est supprime."; exit 1; }
  JETON=$(cat "$FICHIER_JETON"); nettoyer; exit 0
fi
SORTIE=${1:-$RACINE/data/processed/a5}
if [ -e "$FICHIER_JETON" ]; then
  echo "REFUS : une execution precedente n'est pas nettoyee ($FICHIER_JETON). Lancer : bash executer_a5.sh nettoyer"; exit 1
fi
avant=$(jouer "$TESTS" @a5_etat.sql) || { echo "$avant"; exit 1; }
echo "$avant"
# Le jeton est ecrit avant la premiere creation ; noclobber refuse un fichier apparu entre-temps.
JETON=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
( umask 077; set -o noclobber; echo "$JETON" > "$FICHIER_JETON" ) || { echo "A5 : ARRET, jeton non enregistre"; exit 1; }
if ! demarrage=$(jouer "$SQL" @a5_00_demarrer.sql "$P" "$JETON"); then
  echo "$demarrage"
  # Refus avant toute creation : le jeton ne sert a rien. Autre echec : il est garde.
  grep -q 'ORA-20511' <<< "$demarrage" && rm -f "$FICHIER_JETON"
  exit 1
fi
echo "$demarrage"
jouer "$SQL" @a5_01_creer_vue_plate.sql "$JETON"
printf '\nExport\n';    bash "$SQL/a5_exporter.sh" "$SORTIE" || { echo "A5 : ARRET, export"; exit 1; }
jouer "$SQL" @a5_04_tables_relecture.sql "$JETON"
jouer "$SQL" @a5_98_controler.sql "$JETON"
printf '\nRelecture\n'; bash "$SQL/a5_relire.sh" "$SORTIE"   || { echo "A5 : ARRET, relecture"; exit 1; }
# Deux tests independants, en meme temps ; leurs sorties sont affichees dans l'ordre.
T=$(mktemp -d); trap 'rm -r "$T"' EXIT
( jouer "$TESTS" @a5_fichier_test.sql )     > "$T/1" 2>&1 & a=$!
( jouer "$TESTS" @a5_dependances_test.sql ) > "$T/2" 2>&1 & b=$!
wait $a; ca=$?; wait $b; cb=$?; cat "$T/1" "$T/2"
[ $ca = 0 ] && [ $cb = 0 ] || exit 1
jouer "$SQL" @a5_05_decomposer.sql "$JETON"
jouer "$SQL" @a5_06_reconstruire.sql "$JETON"
jouer "$TESTS" @a5_reconstruction_test.sql
jouer "$SQL" @a5_07_bcnf_client.sql "$JETON"
jouer "$TESTS" @a5_bcnf_test.sql
bash "$TESTS/a5_bcnf_negatif_test.sh" "$JETON" || { echo "A5 : ARRET, tests negatifs BCNF"; exit 1; }
nettoyer
apres=$(jouer "$TESTS" @a5_etat.sql) || { echo "$apres"; exit 1; }
echo "$apres"
[ "$avant" = "$apres" ] || { echo "A5 : ARRET, l'etat du schema a change"; exit 1; }
printf '\nA5 : TOUT EST PASSE. Schema identique avant et apres.\n'
