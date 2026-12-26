#!/bin/bash
# Demonstration courte d'un resultat C1, C2 ou C3, commandes affichees.
#   bash executer_capture.sh <c1_01_audit | c1_02_rollback | c2_01_groupe_accepte
#                             | c2_02_groupe_refuse | c3_01_capacite
#                             | c3_02_annulation_historique>
# Jeu d'essai cree avant et retire apres ; chaque demonstration finit par ROLLBACK.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")/.."
mkdir -p /tmp/captures      # trace texte de la meme execution
connexion="$APP_USER/$APP_USER_PASSWORD@//localhost/$SERVICE_BASE"
[ -f "captures/${1:-}.sql" ] || { sed -n '2,6p' captures/executer_capture.sh; exit 2; }
sqlplus -L -s "$connexion" @c1_c2_jeu_essai.sql </dev/null || exit 1
sqlplus -L "$connexion" @captures/session.sql "$1" </dev/null; code=$?
sqlplus -L -s "$connexion" @c1_c2_nettoyage.sql </dev/null | grep Nettoyage || code=1
exit $code
