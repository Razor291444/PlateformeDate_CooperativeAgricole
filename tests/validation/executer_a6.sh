#!/bin/bash
# executer_a6.sh  (Ahmed Moubarak LAHLYAL) : toute la demonstration A6, dans l'ordre.
#
# Dans le conteneur Oracle d'une BASE D'ESSAI deja chargee (L1 et L2), ou les dossiers
# sql/ et tests/ du depot ont ete copies. Variables attendues : APP_USER,
# APP_USER_PASSWORD, SERVICE_BASE ; et MDP_<COMPTE> pour tester les comptes de C6.
#
# S'arrete au premier ecart. Ne supprime jamais MV_CA_SITE_MOIS : si elle existe deja,
# l'etape 02 s'arrete et rien n'est modifie.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
RACINE=$(cd "$(dirname "$0")/../.." && pwd)
P=${APP_USER:?APP_USER absent}; P=${P^^}
: "${APP_USER_PASSWORD:?APP_USER_PASSWORD absent}" "${SERVICE_BASE:?SERVICE_BASE absent}"

# Mot de passe lu par SQL*Plus sur son entree standard, pas sur la ligne de commande.
jouer() {   # jouer <compte> <mot de passe> <dossier> @script [parametres]
  local compte=$1 mdp=$2 dossier=$3 sortie code; shift 3
  printf '\n%s> sqlplus %s@//localhost/%s %s\n' "$dossier" "$compte" "$SERVICE_BASE" "$*"
  sortie=$(cd "$RACINE/$dossier" && printf '"%s"\n' "$mdp" | sqlplus -L -s "$compte@//localhost/$SERVICE_BASE" "$@" 2>&1); code=$?
  printf '%s\n' "$sortie"
  # ORA-12008 et ORA-00942 sont les erreurs attendues des deux derniers tests.
  if [ $code != 0 ] || grep -qE '^(SP2|PLS)-|^ERROR at|no SELECT privilege' <<< "$sortie"; then
    echo "A6 : ARRET, $* (code $code)"; exit 1
  fi
}
proprietaire() { jouer "$P" "$APP_USER_PASSWORD" "$@"; }

proprietaire sql/05_normalization @01_a6_calcul_direct.sql
proprietaire sql/05_normalization @02_a6_creer_vue.sql
proprietaire sql/05_normalization @03_a6_consulter_vue.sql
proprietaire sql/05_normalization @05_a6_verifier_egalite.sql
proprietaire sql/05_normalization @04_a6_actualiser_vue.sql
proprietaire sql/05_normalization @05_a6_verifier_egalite.sql
proprietaire tests/performance    @a6_mesures_repetees.sql
proprietaire tests/validation     @a6_fraicheur_test.sql "$P"
proprietaire tests/validation     @a6_echec_actualisation_test.sql "$P"
n=0
for c in ANALYSTE_COOP AGENT_ANGERS AGENT_LAVAL AGENT_LE_MANS OPERATEUR_COOP AUDITEUR_COOP; do
  v=MDP_$c; [ -n "${!v:-}" ] || continue
  jouer "$c" "${!v}" tests/validation @a6_acces_refuse_test.sql "$P"; n=$((n+1))
done
echo; echo "A6 : TOUT EST PASSE ($n comptes metier testes)."
