#!/bin/bash
# executer_corrections_chargement.sh  (Ahmed Moubarak LAHLYAL) : les corrections de Yasmine
# (PR 83) sur la base installee, sans retouche de ses fichiers. Base d'ESSAI seulement.
#   1. Q7 cumule les places   2. 04_verify.sql sans erreur SQL*Plus   3. triggers reactives
#   apres un chargement en echec   4. exports lances depuis la racine, compares au depot
#   5. executer_non_regression.sh refuse une connexion impossible
#   bash executer_corrections_chargement.sh
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")"; RACINE=$(cd ../.. && pwd)
umask 077; T=$(mktemp -d /tmp/corrections.XXXXXX); trap 'rm -rf "$T"' EXIT; ko=0
constat() { if [ "$2" = "$3" ]; then echo "OK    $1 : $2"; else ko=1; echo "ECART $1 : $2, attendu $3"; fi; }
sql() { ( cd "$1" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$APP_USER@//localhost/$SERVICE_BASE" "$2" 2>&1 ); }
empreinte() { tr -d '\r' < "$1" | sed '/^$/d' | sha256sum | cut -c1-16; }
cat > "$T/etat.sql" <<'F'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 200
SELECT 'commandes ' || (SELECT COUNT(*) FROM COMMANDE) || ', audit ' || (SELECT COUNT(*) FROM AUDIT_COMMANDE)
    || ', triggers actifs ' || (SELECT COUNT(*) FROM USER_TRIGGERS WHERE status = 'ENABLED') || ' sur ' || (SELECT COUNT(*) FROM USER_TRIGGERS) FROM DUAL;
EXIT
F

echo "=== 1. Q7"
sql . @c8_q7.sql | grep -v '^$'; constat "code de c8_q7.sql" "${PIPESTATUS[0]}" 0

echo "=== 2. 04_verify.sql"
sql "$RACINE/sql/02_loading" @04_verify.sql > "$T/verify.txt"; constat "code" $? 0
constat "erreurs ORA ou SP2" "$(grep -cE '^(ORA|SP2)-' "$T/verify.txt")" 0
constat "titres suivis de leur resultat" "$(grep -cE '^(ORPHELINS_|DOUBLONS_EMAIL|MONTANTS_NEGATIFS)' "$T/verify.txt")" 7
grep -E '^(SITE|PERSONNE|CLIENT_SOURCE|PANIER|GROUPE|COMMANDE)[[:space:]]+[0-9]' "$T/verify.txt"

echo "=== 3. Chargement des commandes en echec (deja chargees : cle en double)"
avant=$(sql "$T" @etat.sql); echo "avant : $avant"
{ echo "SET SERVEROUTPUT ON"; echo "WHENEVER SQLERROR EXIT FAILURE ROLLBACK"
  tr -d '\r' < "$RACINE/sql/02_loading/03_load_target.sql" | sed -n '/^ALTER TRIGGER TRG_CMD_R08 *DISABLE/,/^SELECT COUNT(\*) AS nb_commandes/p'; } > "$T/section6.sql"
sql "$T" @section6.sql > "$T/section6.txt"; code=$?
constat "chargement refuse" "$([ $code != 0 ] && grep -o 'ORA-00001' "$T/section6.txt" | head -1)" ORA-00001
constat "etat apres l'echec" "$(sql "$T" @etat.sql)" "$avant"
constat "triggers inactifs" "$(grep -oE '[0-9]+ sur [0-9]+' <<< "$avant" | awk '{print $3-$1}')" 0

echo "=== 4. export_nosql.sql, lance depuis une racine vide"
mkdir -p "$T/racine/data/exports/mongodb" "$T/racine/data/exports/par_site"
sql "$T/racine" "@$RACINE/data/exports/export_nosql.sql" > /dev/null; constat "code" $? 0
for f in par_site/commandes_site_{angers,laval,lemans}.csv; do
  constat "$f, empreinte" "$(empreinte "$T/racine/data/exports/$f")" "$(empreinte "$RACINE/data/exports/$f")"
done
# id_personne est attribue a chaque installation : compare sans lui.
sans_id() { tr -d '\r' < "$1" | sed '/^$/d; s/"id_personne":[0-9]*,//' | sort > "$2"; empreinte "$2"; }
constat "clients, sans id_personne" "$(sans_id "$T/racine/data/exports/mongodb/clients_avec_commandes.json" "$T/a")" "$(sans_id "$RACINE/data/exports/mongodb/clients_avec_commandes.json" "$T/b")"
constat "commandes exportees" "$(grep -c '"id_commande"' "$T/racine/data/exports/mongodb/commandes_denormalized.json")" 369745

echo "=== 5. Controle de connexion de executer_non_regression.sh"
refus() { "${@:2}" bash "$RACINE/tests/validation/executer_non_regression.sh" > "$T/refus.txt" 2>&1; local c=$?; grep -E '^(ECHEC|ORA)' "$T/refus.txt"
          constat "$1, code et tests lances" "$c $(grep -c 'code retour' "$T/refus.txt")" "1 0"; }
refus "mot de passe faux" env APP_USER_PASSWORD=mot_de_passe_faux
refus "service absent" env SERVICE_BASE=ABSENTE
[ $ko = 0 ] && echo "CORRECTIONS DU CHARGEMENT : tout est passe." || echo "CORRECTIONS DU CHARGEMENT : ECHEC"
exit $ko
