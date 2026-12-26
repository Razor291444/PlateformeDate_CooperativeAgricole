#!/bin/bash
# Demonstration C4 a deux sessions, dans un conteneur Oracle de storage-data.
#
#   bash executer_c4.sh tout                     toute la demonstration
# ou, etape par etape (deux terminaux pour les sessions) :
#   bash executer_c4.sh installer                cree le compte jetable COOP_C4
#   bash executer_c4.sh preparer  <scenario>
#   bash executer_c4.sh session A <scenario>     terminal 1
#   bash executer_c4.sh session B <scenario>     terminal 2
#   bash executer_c4.sh controler <scenario>     assertions puis nettoyage
#   bash executer_c4.sh supprimer                retire COOP_C4
#
# Scenarios : avant apres annulation delai trigger
# Chaque session est un processus SQL*Plus, donc une connexion Oracle distincte.
# COOP_C4 a son propre mot de passe, tire au hasard a chaque installation.
set -uo pipefail
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c4
ACCES=/tmp/c4/acces
. ../outils/comptes.sh
SCENARIOS="avant apres annulation delai trigger"

sql() { sqlplus -L -s "COOP_C4/$(mdp COOP_C4)@//localhost/$SERVICE_BASE" "$@" </dev/null; }
sysdba() {   # entree standard : le script
  { [ "$SERVICE_BASE" = XE ] || printf 'SET FEEDBACK OFF\nALTER SESSION SET CONTAINER = %s;\n' "$SERVICE_BASE"
    cat; } | sqlplus -s / as sysdba
}
etape() { "$@" > /tmp/c4/etape.log 2>&1 || { tail -25 /tmp/c4/etape.log; echo "ECHEC : $*"; return 1; }; }
empreinte() {
  printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$APP_USER@//localhost/$SERVICE_BASE" @c4_empreinte.sql \
    | sed '/^$/d'      # ligne vide laissee par la saisie du mot de passe
}

installer() {
  local schema=01_schema/01_schema_oracle.sql
  sysdba < c4_compte.sql || return 1
  vider_acces
  proprietaire COOP_C4 || return 1
  [ "$SERVICE_BASE" = XE ] && schema=02_loading/00_compat_11g.sql
  # Memes scripts que le schema du projet : schema de Ruben, C1-C2, puis C3.
  ( cd "/projet/sql/$(dirname $schema)" && etape sql "@$(basename $schema)" ) || return 1
  etape sql @c4_donnees.sql || return 1
  ( cd /projet/sql/06_transactions \
      && etape sql @00_installer_c1_c2.sql && grep '^OK' /tmp/c4/etape.log \
      && etape sql @08_installer_c3.sql && grep '^OK : TRG' /tmp/c4/etape.log ) || return 1
  sql @c4_outils.sql
}

preparer() {
  local r
  for r in A B; do : > "/tmp/c4/$1_$r.txt"; done   # traces vides : rien d'un essai precedent
  sql @c4_preparer.sql "$1"
}

session() {
  sqlplus -L "COOP_C4/$(mdp COOP_C4)@//localhost/$SERVICE_BASE" \
          @c4_session.sql "$1" "$2" "${C4_PAUSE:-2}" </dev/null
}

# Controles sur les traces des deux sessions, puis sur la base (c4_controler.sql).
controler() {
  local a="/tmp/c4/$1_A.txt" b="/tmp/c4/$1_B.txt" ko=0 sa sb duree erreurs attendue=""
  resultat() {   # resultat <code retour> <libelle>
    if [ "$1" = 0 ]; then echo "OK    $2"; else echo "ECART $2"; ko=1; fi
  }
  sa=$(grep -om1 'SID [0-9]*, serie [0-9]*' "$a"); sb=$(grep -om1 'SID [0-9]*, serie [0-9]*' "$b")
  [ -n "$sa" ] && [ -n "$sb" ] && [ "$sa" != "$sb" ]
  resultat $? "deux sessions distinctes : A = $sa ; B = $sb"

  case "$1" in
    apres)   attendue="ORA-20107 " ;;
    delai)   attendue="ORA-20108 " ;;
    trigger) attendue="ORA-20003 " ;;
  esac
  # ORA-06512 et ORA-04088 accompagnent toute erreur PL/SQL ou de trigger.
  erreurs=$(grep -ohE '^ORA-[0-9]+' "$a" "$b" | grep -vE 'ORA-(06512|04088)' | sort -u | tr '\n' ' ')
  [ "$erreurs" = "$attendue" ]
  resultat $? "erreur attendue : ${attendue:-aucune} ; observee : ${erreurs:-aucune}"

  if [ "$1" = avant ]; then
    [ "$(cat "$a" "$b" | grep -cE '^ +101 Angers +5 +4 +1$')" = 2 ]
    resultat $? "les deux sessions ont lu 1 place restante"
  else
    grep -q 'la session B (SID .*) attend la mienne' "$a"
    resultat $? "Oracle signale que B attend A"
    duree=$(sed -n 's/.*tentative, duree \([0-9.]*\) s.*/\1/p' "$b")
    if [ "$1" = delai ]; then
      awk -v d="$duree" 'BEGIN { exit !(d >= 9.5 && d < 13) }'
    else
      awk -v d="$duree" 'BEGIN { exit !(d >= 1 && d < 10) }'
    fi
    resultat $? "duree de la tentative de B : $duree s"
  fi

  sql @c4_controler.sql "$1" || ko=1
  if [ $ko = 0 ]; then echo "C4 $1 : REUSSI"; else echo "C4 $1 : ECHEC"; return 1; fi
}

supprimer() { sysdba < c4_supprimer_compte.sql && vider_acces; }

tout() {
  local etat_avant etat_apres ko=0 s r
  etat_avant=$(empreinte)
  if installer; then
    for s in $SCENARIOS; do
      echo; echo "################ SCENARIO $s"
      preparer "$s" || { ko=1; break; }
      session A "$s" > /dev/null & session B "$s" > /dev/null & wait
      for r in A B; do echo; echo "======== SESSION $r"; cat "/tmp/c4/${s}_$r.txt"; done
      echo; echo "======== CONTROLE"
      controler "$s" || ko=1
    done
  else
    ko=1
  fi
  echo; echo "################ FIN"
  secrets_absents "$(mdp COOP_C4)" "$APP_USER_PASSWORD" || ko=1
  supprimer || ko=1
  etat_apres=$(empreinte)
  echo "Schema $APP_USER avant : $etat_avant"
  echo "Schema $APP_USER apres : $etat_apres"
  if [[ "$etat_avant" == CLIENT_SOURCE=* && "$etat_avant" = "$etat_apres" ]]; then echo "OK : donnees du projet inchangees."
  else echo "ECART : donnees du projet modifiees ou empreinte illisible"; ko=1; fi
  if [ $ko = 0 ]; then echo "C4 : tous les scenarios sont passes."; else echo "C4 : ECHEC"; fi
  return $ko
}

case "${1:-} ${2:-}" in
  "tout "|"installer "|"supprimer "|"empreinte ") "$1" ;;
  "preparer "?*|"controler "?*) "$1" "$2" ;;
  "session A"|"session B") session "$2" "${3:?scenario manquant}" ;;
  *) sed -n '2,15p' "$0"; exit 2 ;;
esac
