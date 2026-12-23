#!/bin/bash
# Relance C4, C5 puis C6, l'un apres l'autre, et affiche une synthese. Sorties
# completes dans /tmp/synthese.
#   bash /projet/tests/outils/executer_c4_c5_c6.sh
set -uo pipefail
umask 077
mkdir -p /tmp/synthese
ko=0
echo 'SELECT banner FROM V$VERSION WHERE ROWNUM = 1;' | sqlplus -s / as sysdba | grep Oracle
for t in c4:concurrency/executer_c4.sh c5:validation/c5/executer_c5.sh c6:validation/c6/executer_c6.sh; do
  trace="/tmp/synthese/${t%%:*}.txt"
  bash "/projet/tests/${t#*:}" tout > "$trace" 2>&1; code=$?; [ $code = 0 ] || ko=1
  echo; echo "$(date +%H:%M:%S)  $(basename "${t#*:}") tout : code retour $code"
  grep -E '^ECART|ECHEC|REUSSI|controles sont|matrice :|secret\(s\) cherche|rotation|arret brutal|restants|inchangees|sont passes\.$' "$trace" \
    | cut -c1-105 | sed 's/^/    /'
done
echo
[ $ko = 0 ] && echo "C4, C5 et C6 : tout est passe." || echo "C4, C5 et C6 : ECHEC"
exit $ko
