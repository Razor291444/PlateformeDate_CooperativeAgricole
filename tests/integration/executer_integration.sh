#!/bin/bash
# executer_integration.sh  (Ahmed Moubarak LAHLYAL) : les contributions installees
# ensemble (C8, perimetre complet). Apres scripts/installation/installer.sh installer.
#
#   bash executer_integration.sh acces     qui peut lire les copies L5 et L6
#   bash executer_integration.sh secrets   mots de passe absents des textes SQL et des journaux
#   bash executer_integration.sh index     le controle de capacite utilise l'index d'Amine
#   bash executer_integration.sh panne     demonstration de panne d'Amine, controlee, puis
#                                          commandes groupees pendant la panne de Laval
#
# Une base d'ESSAI seulement : "panne" verrouille SITE_LAVAL, puis le deverrouille,
# meme apres une erreur. L'installation normale ne lance jamais ces demonstrations.
set -uo pipefail
cd "$(dirname "$0")"
RACINE=$(cd ../.. && pwd)
. "$RACINE/sql/08_security/c6_saisie.sh"
. "$RACINE/scripts/installation/repondre.sh"
umask 077
ko=0
compte() { local n=$1 m=$2; shift 2; printf '"%s"\n' "$m" | sqlplus -L -s "$(cible "$n")" "$@"; }
jouer()  { local n=$1 v=$2; shift 2; echo; echo "################ $n $*"; compte "$n" "${!v}" "$@" || { ko=1; echo "ECHEC : $n $1"; }; }
fin()    { [ $ko = 0 ] && echo && echo "INTEGRATION $1 : tout est passe." || { echo "INTEGRATION $1 : ECHEC"; exit 1; }; }

acces() {
  local c
  for c in ANALYSTE_COOP AGENT_ANGERS AGENT_LAVAL AGENT_LE_MANS OPERATEUR_COOP AUDITEUR_COOP; do
    jouer $c MDP_$c @c8_copies_refusees.sql
  done
  jouer SITE_ANGERS MDP_SITE_ANGERS @c8_site.sql 169685 9307 SITE_LAVAL
  jouer SITE_LAVAL  MDP_SITE_LAVAL  @c8_site.sql 81766  4630 SITE_LEMANS
  jouer SITE_LEMANS MDP_SITE_LEMANS @c8_site.sql 118294 6600 SITE_ANGERS
  fin acces
}

index() {   # plan de la requete exacte de TRG_CMD_CAPACITE
  jouer COOP APP_USER_PASSWORD @c8_index.sql
  fin index
}

secrets() {   # les scripts de distribution ecrivent un mot de passe dans du SQL
  local v l=()
  ACCES=/tmp/integration.acces; . "$RACINE/tests/outils/comptes.sh"
  for v in APP_USER_PASSWORD ${!MDP_@}; do l+=("${!v}"); done
  secrets_absents "${l[@]}" || ko=1
  for v in APP_USER_PASSWORD ${!MDP_@}; do
    grep -rqF -- "${!v}" /journal /echanges 2>/dev/null && { ko=1; echo "ECART $v retrouve dans les journaux ou les exports"; }
  done
  [ $ko = 0 ] && echo "OK    ${#l[@]} secret(s) cherche(s) dans /journal et /echanges, aucun retrouve"
  fin secrets
}

verrou() { printf 'ALTER USER SITE_LAVAL ACCOUNT %s;\nEXIT\n' "$1" | admin | grep -v '^$'; }
etat_laval() { printf "SET HEADING OFF FEEDBACK OFF PAGESIZE 0\nSELECT account_status FROM DBA_USERS WHERE username = 'SITE_LAVAL';\nEXIT\n" | admin | tr -d '[:space:]'; }
constat() { if [ "$2" = "$3" ]; then echo "OK    $1 : $2"; else ko=1; echo "ECART $1 : $2, attendu $3"; fi; }

panne() {
  local s=/tmp/panne.txt
  [ "$(etat_laval)" = OPEN ] || { echo "REFUS : SITE_LAVAL absent ou deja verrouille"; exit 1; }
  trap 'verrou UNLOCK > /dev/null' EXIT
  echo "################ SYSDBA @03_panne_site.sql (Amine)"
  ( cd "$RACINE/sql/09_distribution" && REPONSES=("$APP_USER_PASSWORD") && repondre 1 admin @03_panne_site.sql ) > $s 2>&1
  grep -v '^$' $s
  echo "################ controle de cette sortie"
  constat "erreurs ORA-28000 pendant la panne (Laval, vue globale, Angers par la vue)" "$(grep -c 'ORA-28000' $s)" 3
  constat "autres erreurs" "$(grep -E '^(ORA|SP2)-' $s | grep -vcE 'ORA-(28000|02063)')" 0
  tr '\t' ' ' < $s > $s.b; mv $s.b $s
  constat "Angers lu pendant et apres la panne" "$(grep -cE '(^| )169685$' $s)" 2
  constat "Laval lu apres la reprise seulement" "$(grep -cE '(^| )81766$' $s)" 1
  constat "apres la reprise, manquantes et en trop" "$(tail -4 $s | tr '\t' ' ' | grep -E '^ +[0-9]+ +[0-9]+ *$' | xargs)" "0 0"
  constat "SITE_LAVAL apres la demonstration" "$(etat_laval)" OPEN

  echo; echo "################ commandes groupees centrales pendant une nouvelle panne de Laval"
  verrou LOCK; constat "SITE_LAVAL" "$(etat_laval)" "LOCKED"
  SANS_COPIES=1 bash executer_c8.sh metier > /tmp/panne_metier.txt 2>&1 || ko=1
  grep -E 'groupe|C8 metier|ECART|ECHEC|identiques' /tmp/panne_metier.txt
  verrou UNLOCK; constat "SITE_LAVAL apres la reprise" "$(etat_laval)" OPEN
  trap - EXIT
  fin panne
}
case "${1:-}" in acces|secrets|index|panne) "$1" ;; *) sed -n '2,13p' "$0"; exit 2 ;; esac
