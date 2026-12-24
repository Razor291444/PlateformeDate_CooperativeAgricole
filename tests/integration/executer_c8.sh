#!/bin/bash
# Tests de l'installation integree (C8), dans le schema COOP reellement protege.
#
#   bash executer_c8.sh metier       comptes metier reels, C7 active, puis nettoyage
#   bash executer_c8.sh relance      une deuxieme installation ne change rien
#   bash executer_c8.sh empreinte    donnees, sites, droits et objets
#
# A lancer apres scripts/installation/installer.sh installer.
set -uo pipefail
cd "$(dirname "$0")"
RACINE=$(cd ../.. && pwd)
. "$RACINE/sql/08_security/c6_saisie.sh"
umask 077
ko=0

compte() {   # compte <nom> <mot de passe> @script [parametres]
  local n=$1 m=$2; shift 2
  printf '"%s"\n' "$m" | sqlplus -L -s "$(cible "$n")" "$@"
}
proprietaire() { compte COOP "$APP_USER_PASSWORD" "$@"; }
metier() {   # metier <compte> @script [parametres]
  local n=$1 v=MDP_$1; shift
  echo; echo "################ $n $1"
  compte "$n" "${!v}" "$@" || { ko=1; echo "ECHEC : $n $1"; }
}
empreinte() { proprietaire @c8_empreinte.sql | sed '/^$/d'; }
compter() {   # compter <id_site> <table> : vu par le proprietaire
  printf "SET HEADING OFF FEEDBACK OFF PAGESIZE 0\nSELECT COUNT(*) FROM %s JOIN PANIER p ON p.id_panier = x.id_panier WHERE p.id_site = %s;\nEXIT\n" "$2 x" "$1" > /tmp/c8_compter.sql
  proprietaire @/tmp/c8_compter.sql | tr -dc '0-9'
}
objet() {   # objet <nom> : 1 si le proprietaire a une vue de ce nom
  printf "SET HEADING OFF FEEDBACK OFF PAGESIZE 0\nSELECT COUNT(*) FROM USER_VIEWS WHERE view_name = '%s';\nEXIT\n" "$1" > /tmp/c8_objet.sql
  proprietaire @/tmp/c8_objet.sql | tr -dc '0-9'
}
nettoyer() {
  proprietaire @c8_droit_temporaire.sql REVOKE > /dev/null 2>&1
  proprietaire @c8_inscription.sql RETIRER || ko=1
  ( cd ../validation && proprietaire @c1_c2_nettoyage.sql | grep Nettoyage ) || ko=1
}

metiers() {
  local avant apres a l m
  avant=$(empreinte)
  [[ "$avant" == CLIENT_SOURCE=* ]] || { echo "ECHEC : installation absente ou illisible"; return 1; }
  trap 'nettoyer; exit 130' INT TERM
  ( cd ../validation && proprietaire @c1_c2_jeu_essai.sql | grep Jeu ) || return 1
  proprietaire @c8_inscription.sql CREER || { nettoyer; return 1; }
  metier OPERATEUR_COOP @c8_operateur.sql
  a=$(compter 2 COMMANDE); l=$(compter 3 COMMANDE); m=$(compter 4 COMMANDE)
  metier AGENT_ANGERS  @c8_agent.sql Angers    "$a" "$(compter 2 PANIER)" "Angers 1 CONFIRMEE"
  metier AGENT_LAVAL   @c8_agent.sql Laval     "$l" "$(compter 3 PANIER)" "Laval 2 CONFIRMEE"
  metier AGENT_LE_MANS @c8_agent.sql "Le Mans" "$m" "$(compter 4 PANIER)" "Le Mans 1 CONFIRMEE"
  if [ $((a + l + m)) = 369748 ]; then echo "OK    $a + $l + $m = 369748 : chaque commande appartient a un seul site"
  else ko=1; echo "ECART $a + $l + $m, 369748 attendu"; fi
  # Installation complete : les copies L5 et L6 ne suivent pas ces trois commandes.
  if [ -z "${SANS_COPIES:-}" ] && [ "$(objet V_COMMANDE_GLOBALE)" = 1 ]; then
    echo; echo "################ COOP @c8_copies.sql"; proprietaire @c8_copies.sql || ko=1
  fi
  metier ANALYSTE_COOP @c8_analyste.sql
  metier AUDITEUR_COOP @c8_auditeur.sql
  echo; proprietaire @c8_droit_temporaire.sql GRANT || ko=1
  metier AGENT_ANGERS  @c8_filtrage.sql "$a"
  proprietaire @c8_droit_temporaire.sql REVOKE || ko=1
  echo; nettoyer; trap - INT TERM
  apres=$(empreinte)
  echo "Avant : $avant"; echo "Apres : $apres"
  if [ "$avant" = "$apres" ]; then echo "OK    donnees, sites, droits et objets identiques"; else ko=1; echo "ECART apres nettoyage"; fi
  ( cd "$RACINE/sql/08_security" && admin @04_c6_verifier.sql COOP ROLE_COOP </dev/null | tail -1 | grep 'aucun ecart' ) || ko=1
  [ $ko = 0 ] && echo "C8 metier : tout est passe." || { echo "C8 metier : ECHEC"; return 1; }
}

relance() {
  local avant apres t code
  avant=$(empreinte)
  for t in installer reprendre; do
    echo "\$ installer.sh $t"; bash "$RACINE/scripts/installation/installer.sh" $t; code=$?; echo "code retour : $code"
    [ $code = 3 ] || ko=1
  done
  apres=$(empreinte)
  echo "Avant : $avant"; echo "Apres : $apres"
  [[ "$avant" == CLIENT_SOURCE=* && "$avant" = "$apres" ]] || ko=1
  [ $ko = 0 ] && echo "C8 relance : refusee deux fois (code 3), rien n'a change." || { echo "C8 relance : ECHEC"; return 1; }
}

case "${1:-}" in
  metier)    metiers ;;
  relance)   relance ;;
  empreinte) empreinte ;;
  *) sed -n '2,8p' "$0"; exit 2 ;;
esac
