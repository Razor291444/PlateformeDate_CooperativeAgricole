#!/bin/bash
# Tests C6 : roles, vues et droits, avec de vrais comptes Oracle jetables.
#
#   bash executer_c6.sh tout               installe, teste, retire tout
# ou, etape par etape :
#   bash executer_c6.sh installer          COOP_C6, roles ROLE_C6_*, vues, comptes
#   bash executer_c6.sh tester
#   bash executer_c6.sh capture <compte> <nom>   demonstration, commandes affichees
#   bash executer_c6.sh supprimer          comptes et roles inscrits au registre
#
# Les mots de passe sont tires au hasard a chaque installation et restent dans
# le conteneur, dans un fichier lisible par le seul compte oracle.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c6 /tmp/captures
SECURITE=/projet/sql/08_security
PDB=""; [ "$SERVICE_BASE" = XE ] || PDB="ORACLE_PDB_SID=$SERVICE_BASE"
COMPTES="C6_ANALYSTE:ROLE_C6_ANALYSTE C6_AGENT_ANGERS:ROLE_C6_AGENT_SITE C6_AGENT_LAVAL:ROLE_C6_AGENT_SITE
         C6_OPERATEUR:ROLE_C6_OPERATEUR C6_AUDITEUR:ROLE_C6_AUDITEUR"

mdp() { sed -n "s/^$1 //p" /tmp/c6/acces; }
nouveau_mdp() { printf 'a%s' "$(head -c 60 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | cut -c1-24)"; }
sql() {   # sql <compte> @script [parametres]
  local compte=$1; shift
  sqlplus -L -s "$compte/$(mdp "$compte")@//localhost/$SERVICE_BASE" "$@" </dev/null
}
sysdba() {   # entree standard : des commandes SQL*Plus
  { [ "$SERVICE_BASE" = XE ] || printf 'SET FEEDBACK OFF\nALTER SESSION SET CONTAINER = %s;\n' "$SERVICE_BASE"
    cat; } | sqlplus -s / as sysdba
}
etape() { "$@" > /tmp/c6/etape.log 2>&1 || { tail -25 /tmp/c6/etape.log; echo "ECHEC : installation"; return 1; }; }
masquer() { local t; t=$(cat); [ -n "$1" ] && t=${t//"$1"/***}; printf '%s\n' "$t"; }

installer() {
  local schema=01_schema/01_schema_oracle.sql p c r
  : > /tmp/c6/acces
  p=$(nouveau_mdp)
  { echo "DEFINE mdp = \"$p\""; cat c6_environnement.sql; } | sysdba 2>&1 | masquer "$p"
  [ "${PIPESTATUS[1]}" = 0 ] || return 1
  echo "COOP_C6 $p" >> /tmp/c6/acces
  [ "$SERVICE_BASE" = XE ] && schema=02_loading/00_compat_11g.sql
  # Memes scripts que le schema du projet : schema de Ruben, C1-C2, C3, puis C6.
  ( cd "/projet/sql/$(dirname $schema)" && etape sql COOP_C6 "@$(basename $schema)" ) || return 1
  ( cd /projet/sql/06_transactions \
      && etape sql COOP_C6 @00_installer_c1_c2.sql && grep '^OK' /tmp/c6/etape.log \
      && etape sql COOP_C6 @08_installer_c3.sql && grep '^OK : TRG' /tmp/c6/etape.log ) || return 1

  echo "@$SECURITE/01_c6_roles.sql ROLE_C6" | sysdba || return 1
  for r in ANALYSTE AGENT_SITE OPERATEUR AUDITEUR; do
    echo "@c6_inscrire.sql ROLE_C6_$r" | sysdba || return 1
  done
  sql COOP_C6 @$SECURITE/02_c6_vues.sql || return 1
  sql COOP_C6 @$SECURITE/03_c6_privileges.sql ROLE_C6 || return 1
  for c in $COMPTES; do
    p=$(nouveau_mdp)
    # Script en argument : l'entree standard ne porte que la reponse a la saisie masquee.
    echo "$p" | env $PDB sqlplus -s / as sysdba @$SECURITE/05_c6_creer_compte.sql "${c%:*}" "${c#*:}" 2>&1 | masquer "$p"
    [ "${PIPESTATUS[1]}" = 0 ] || return 1
    echo "@c6_inscrire.sql ${c%:*}" | sysdba || return 1
    echo "${c%:*} $p" >> /tmp/c6/acces
  done
  sql COOP_C6 @c6_donnees.sql
}

ko=0
essai() {   # essai <identique|change> <compte> @script [parametres]
  local effet=$1 avant apres; shift
  echo; echo "################ $*"
  avant=$(sql COOP_C6 @c6_empreinte.sql)
  sql "$@" || { echo "ECHEC : $*"; ko=1; }
  apres=$(sql COOP_C6 @c6_empreinte.sql)
  if [[ "$avant" != COMMANDE=* || "$apres" != COMMANDE=* ]]; then echo "ECART empreinte illisible"; ko=1
  elif [ "$effet" = identique ] && [ "$avant" != "$apres" ]; then
    echo "ECART contenu modifie : $avant -> $apres"; ko=1
  elif [ "$effet" = identique ]; then echo "OK    aucun effet sur COOP_C6 (tables, droits, objets)"
  else echo "Avant : $avant"; echo "Apres : $apres"; fi
}

tester() {
  ko=0
  essai identique COOP_C6         @c6_temoin.sql
  essai identique C6_OPERATEUR    @c6_test_operateur_refus.sql
  essai change    C6_OPERATEUR    @c6_test_operateur_package.sql
  essai identique C6_ANALYSTE     @c6_test_analyste.sql
  essai identique C6_AGENT_ANGERS @c6_test_agent.sql Angers C6_AGENT_LAVAL 9000000000003
  essai identique C6_AGENT_LAVAL  @c6_test_agent.sql Laval C6_AGENT_ANGERS 9000000000002
  essai identique C6_AUDITEUR     @c6_test_auditeur.sql
  echo; echo "################ matrice des droits"
  matrice || { echo "ECHEC : matrice"; ko=1; }
  echo; echo "################ nettoyage du jeu d'essai"
  sql COOP_C6 @c6_nettoyer.sql || ko=1
  return $ko
}
matrice() { echo "@$SECURITE/04_c6_verifier.sql COOP_C6 ROLE_C6" | sysdba; }

capture() {
  [ -f "../captures/$2.sql" ] && [ -n "$(mdp "$1")" ] || { echo "Compte ou demonstration inconnus : $1 $2"; return 2; }
  sqlplus -L "$1/$(mdp "$1")@//localhost/$SERVICE_BASE" @../captures/session.sql "$2" </dev/null
}

supprimer() { sysdba < c6_supprimer.sql && : > /tmp/c6/acces; }
empreinte() { bash ../../concurrency/executer_c4.sh empreinte; }

tout() {
  local etat_avant etat_apres total=0
  etat_avant=$(empreinte)
  { installer && tester; } || total=1
  echo; echo "################ FIN"
  supprimer || total=1
  etat_apres=$(empreinte)
  echo "Schema $APP_USER avant : $etat_avant"
  echo "Schema $APP_USER apres : $etat_apres"
  if [[ "$etat_avant" == CLIENT_SOURCE=* && "$etat_avant" = "$etat_apres" ]]; then echo "OK : donnees du projet inchangees."
  else echo "ECART : donnees du projet modifiees ou empreinte illisible"; total=1; fi
  if [ $total = 0 ]; then echo "C6 : tous les tests sont passes."; else echo "C6 : ECHEC"; fi
  return $total
}

case "${1:-} ${2:-}" in
  "tout "|"installer "|"tester "|"matrice "|"supprimer ") "$1" ;;
  "capture "?*) capture "$2" "${3:?demonstration manquante}" ;;
  *) sed -n '2,13p' "$0"; exit 2 ;;
esac
