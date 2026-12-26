#!/bin/bash
# Relance C1, C2, C3 et le nettoyage N1-N3, l'un apres l'autre : chaque script
# compare l'etat de toute la base avant et apres. Sorties completes dans /tmp/nr.
#   bash executer_non_regression.sh
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")"
mkdir -p /tmp/nr
# Mot de passe par l'entree standard, pas dans la liste des processus.
connexion="$APP_USER@//localhost/$SERVICE_BASE"
# Controle initial : le code de SQL*Plus et une vraie banniere sont exiges. Une erreur de
# connexion contient aussi le mot "Oracle" (adresse d'aide) : elle ne doit pas passer.
echo "WHENEVER SQLERROR EXIT FAILURE
SET HEADING OFF FEEDBACK OFF PAGESIZE 0
SELECT 'VERSION ' || banner FROM v\$version WHERE ROWNUM = 1;
EXIT" > /tmp/nr/version.sql
version=$(printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$connexion" @/tmp/nr/version.sql 2>&1); code=$?
if [ $code != 0 ] || ! grep -q '^VERSION Oracle' <<< "$version"; then
  echo "ECHEC : connexion de $APP_USER a $SERVICE_BASE impossible (code $code). Aucun test lance."
  grep -E '^(ORA|SP2)-' <<< "$version" | head -3
  exit 1
fi
sed -n 's/^VERSION //p' <<< "$version"
ko=0
for t in c1_triggers_audit_demo c2_commande_groupee_test c3_capacite_test c1_c2_nettoyage_test \
         ../../sql/06_transactions/07_verifier_c3; do
  trace="/tmp/nr/$(basename $t).txt"
  ( cd "$(dirname $t)" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$connexion" "@$(basename $t).sql" ) > "$trace" 2>&1
  code=$?; [ $code = 0 ] || ko=1
  echo; echo "$(date +%H:%M:%S)  $(basename $t).sql : code retour $code"
  grep -E '^OK N[123] |passes\.$|^OK : TRG|ECART|ECHEC' "$trace" | sed 's/^/    /'
done
echo
[ $ko = 0 ] && echo "NON-REGRESSION : tout est passe." || echo "NON-REGRESSION : ECHEC"
exit $ko
