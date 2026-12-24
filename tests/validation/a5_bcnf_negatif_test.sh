#!/bin/bash
# a5_bcnf_negatif_test.sh <JETON>  (Ahmed Moubarak LAHLYAL)
# A5 : a5_bcnf_test.sql sait-il echouer ? Lance par executer_a5.sh, apres a5_bcnf_test.sql.
#
# Trois erreurs sont introduites l'une apres l'autre dans les COPIES A5_BCNF_*, jamais
# dans les tables du projet. Pour chacune : le test doit echouer (code non nul, ORA-20506,
# aucune conclusion favorable), puis reussir une fois la donnee retablie.
# La propriete des copies est verifiee avant la premiere modification.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
RACINE=$(cd "$(dirname "$0")/../.." && pwd); SQL=$RACINE/sql/05_normalization; TESTS=$RACINE/tests/validation
JETON=${1:?jeton attendu}; P=${APP_USER:?}; P=${P^^}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fichier() { ( cd "$1" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$P@//localhost/$SERVICE_BASE" "${@:2}" ) 2>&1; }
arret() { echo "  ECART $1"; exit 1; }
modifier() { # modifier "<ordre SQL>" : exactement une ligne, sinon annule
  printf 'SET FEEDBACK OFF\nWHENEVER SQLERROR EXIT FAILURE ROLLBACK\nBEGIN\n  %s\n  IF SQL%%ROWCOUNT <> 1 THEN RAISE_APPLICATION_ERROR(-20507, SQL%%ROWCOUNT || '"' ligne(s) au lieu de 1'"'); END IF;\n  COMMIT;\nEND;\n/\n' "$1" > "$T/m.sql"
  fichier "$T" @m.sql > "$T/m" || { cat "$T/m"; arret "modification impossible"; }; }
tester() { fichier "$TESTS" @a5_bcnf_test.sql > "$T/r"; CODE=$?; }
conclusion() { grep -c "A L'IDENTIQUE" "$T/r"; }
cas() { # cas "<titre>" "<erreur introduite>" "<retablissement>"
  echo "$1"
  modifier "$2"; tester
  grep -E '^ *ECART|^ORA-20506' "$T/r" | sed 's/^ */        /'
  [ $CODE != 0 ] && grep -q '^ORA-20506' "$T/r" && [ "$(conclusion)" = 0 ] || arret "le test n'a pas echoue (code $CODE)"
  echo "  OK    Test en echec, code $CODE, aucune conclusion favorable"
  modifier "$3"; tester
  [ $CODE = 0 ] && [ "$(conclusion)" = 1 ] || { cat "$T/r"; arret "le test echoue encore apres retablissement"; }
  echo "  OK    Donnee retablie : test reussi, code 0"; }

echo; echo "=== A5, tests negatifs : le controle BCNF sait-il echouer ? ==="
fichier "$SQL" @a5_98_controler.sql "$JETON" > "$T/p" || { cat "$T/p"; arret "propriete des copies non prouvee, rien n'est modifie"; }
grep . "$T/p"
AVEC="(SELECT MIN(id_client_source) FROM A5_CLIENT_SOURCE WHERE email_source IS NOT NULL)"
SANS="(SELECT MIN(id_client_source) FROM A5_CLIENT_SOURCE WHERE email_source IS NULL)"
cas "1. Attribut non cle : un nom_source modifie dans A5_BCNF_CLIENT" \
    "UPDATE A5_BCNF_CLIENT SET nom_source = nom_source || '?' WHERE id_client_source = $AVEC;" \
    "UPDATE A5_BCNF_CLIENT c SET nom_source = (SELECT o.nom_source FROM A5_CLIENT_SOURCE o WHERE o.id_client_source = c.id_client_source) WHERE id_client_source = $AVEC;"
cas "2. Identifiant en double : un client avec courriel ajoute a A5_BCNF_SANS_COURRIEL" \
    "INSERT INTO A5_BCNF_SANS_COURRIEL (id_client_source, id_personne) SELECT id_client_source, id_personne FROM A5_CLIENT_SOURCE WHERE id_client_source = $AVEC;" \
    "DELETE FROM A5_BCNF_SANS_COURRIEL WHERE id_client_source = $AVEC;"
cas "3. Ligne perdue : un client sans courriel retire de A5_BCNF_SANS_COURRIEL" \
    "DELETE FROM A5_BCNF_SANS_COURRIEL WHERE id_client_source = $SANS;" \
    "INSERT INTO A5_BCNF_SANS_COURRIEL (id_client_source, id_personne) SELECT id_client_source, id_personne FROM A5_CLIENT_SOURCE WHERE id_client_source = $SANS;"
echo "A5 BCNF NEGATIF : LES TROIS ERREURS SONT DETECTEES, LES COPIES SONT RETABLIES"
