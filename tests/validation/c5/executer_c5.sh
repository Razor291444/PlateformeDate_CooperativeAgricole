#!/bin/bash
# Tests C5 : erreurs et annulations, dans le compte jetable COOP_C5.
#
#   bash executer_c5.sh tout              installe, teste, retire le compte
# ou, etape par etape :
#   bash executer_c5.sh installer
#   bash executer_c5.sh tester
#   bash executer_c5.sh capture <nom>     demonstration courte, commandes affichees
#   bash executer_c5.sh supprimer
#
# Demonstrations : c5_01_groupe_refuse c5_02_erreur_pendant_creation
#   c5_03_rollback_appelant c5_04_annulation_metier
#   c5_05_operation_anterieure_preservee
#
# COOP_C5 a son propre mot de passe, tire au hasard a chaque installation.
set -uo pipefail
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c5 /tmp/captures
ACCES=/tmp/c5/acces
. ../../outils/comptes.sh

sql() { sqlplus -L -s "COOP_C5/$(mdp COOP_C5)@//localhost/$SERVICE_BASE" "$@" </dev/null; }
sysdba() {   # entree standard : le script
  { [ "$SERVICE_BASE" = XE ] || printf 'SET FEEDBACK OFF\nALTER SESSION SET CONTAINER = %s;\n' "$SERVICE_BASE"
    cat; } | sqlplus -s / as sysdba
}
etape() { "$@" > /tmp/c5/etape.log 2>&1 || { tail -25 /tmp/c5/etape.log; echo "ECHEC : installation"; return 1; }; }
empreinte() { bash ../../concurrency/executer_c4.sh empreinte; }

installer() {
  local schema=01_schema/01_schema_oracle.sql
  sysdba < c5_compte.sql || return 1
  vider_acces
  proprietaire COOP_C5 || return 1
  [ "$SERVICE_BASE" = XE ] && schema=02_loading/00_compat_11g.sql
  # Memes scripts que le schema du projet : schema de Ruben, C1-C2, puis C3.
  ( cd "/projet/sql/$(dirname $schema)" && etape sql "@$(basename $schema)" ) || return 1
  etape sql @c5_sites.sql || return 1
  ( cd /projet/sql/06_transactions \
      && etape sql @00_installer_c1_c2.sql && grep '^OK' /tmp/c5/etape.log \
      && etape sql @08_installer_c3.sql && grep '^OK : TRG' /tmp/c5/etape.log ) || return 1
  sql @c5_outils.sql
}

tester() {   # trois connexions successives ; chacune depend de la precedente
  local s
  for s in c5_1_creation_annulation c5_2_relecture_reutilisation c5_3_nettoyage; do
    echo; echo "################ $s.sql"
    sql "@$s.sql" || { echo "ECHEC : $s.sql, suite non executee"; return 1; }
  done
}

capture() {
  local code
  [ -f "../captures/$1.sql" ] || { echo "Demonstration inconnue : $1"; return 2; }
  sql @../c1_c2_jeu_essai.sql || return 1
  sqlplus -L "COOP_C5/$(mdp COOP_C5)@//localhost/$SERVICE_BASE" @../captures/session.sql "$1" </dev/null; code=$?
  sql @../c1_c2_nettoyage.sql | grep Nettoyage || code=1
  return $code
}

supprimer() { sysdba < c5_supprimer_compte.sql && vider_acces; }

tout() {
  local etat_avant etat_apres ko=0
  etat_avant=$(empreinte)
  { installer && tester; } || ko=1
  echo; echo "################ FIN"
  secrets_absents "$(mdp COOP_C5)" "$APP_USER_PASSWORD" || ko=1
  supprimer || ko=1
  etat_apres=$(empreinte)
  echo "Schema $APP_USER avant : $etat_avant"
  echo "Schema $APP_USER apres : $etat_apres"
  if [[ "$etat_avant" == CLIENT_SOURCE=* && "$etat_avant" = "$etat_apres" ]]; then echo "OK : donnees du projet inchangees."
  else echo "ECART : donnees du projet modifiees ou empreinte illisible"; ko=1; fi
  if [ $ko = 0 ]; then echo "C5 : tous les scenarios sont passes."; else echo "C5 : ECHEC"; fi
  return $ko
}

case "${1:-} ${2:-}" in
  "tout "|"installer "|"tester "|"supprimer ") "$1" ;;
  "capture "?*) capture "$2" ;;
  *) sed -n '2,14p' "$0"; exit 2 ;;
esac
