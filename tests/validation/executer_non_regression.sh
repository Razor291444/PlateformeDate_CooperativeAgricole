#!/bin/bash
# Relance C1, C2, C3 et le nettoyage N1-N3, l'un apres l'autre : chaque script
# compare l'etat de toute la base avant et apres. Sorties completes dans /tmp/nr.
#   bash executer_non_regression.sh
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")"
mkdir -p /tmp/nr
connexion="$APP_USER/$APP_USER_PASSWORD@//localhost/$SERVICE_BASE"
echo "SELECT banner FROM v\$version WHERE ROWNUM = 1;" | sqlplus -L -s "$connexion" | grep Oracle
ko=0
for t in c1_triggers_audit_demo c2_commande_groupee_test c3_capacite_test c1_c2_nettoyage_test \
         ../../sql/06_transactions/07_verifier_c3; do
  trace="/tmp/nr/$(basename $t).txt"
  ( cd "$(dirname $t)" && sqlplus -L -s "$connexion" "@$(basename $t).sql" </dev/null ) > "$trace" 2>&1
  code=$?; [ $code = 0 ] || ko=1
  echo; echo "$(date +%H:%M:%S)  $(basename $t).sql : code retour $code"
  grep -E '^OK N[123] |passes\.$|^OK : TRG|ECART|ECHEC' "$trace" | sed 's/^/    /'
done
echo
[ $ko = 0 ] && echo "NON-REGRESSION : tout est passe." || echo "NON-REGRESSION : ECHEC"
exit $ko
