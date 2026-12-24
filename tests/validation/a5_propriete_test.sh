#!/bin/bash
# a5_propriete_test.sh  (Ahmed Moubarak LAHLYAL)
# A5 : le nettoyage ne retire que ce que l'execution a cree. Cinq scenarios.
#
#   bash a5_propriete_test.sh <SCHEMA> A|B|C|D|E ...
#
# A LANCER SEULEMENT DANS UN SCHEMA D'ESSAI, sans autre travail en cours : le test cree
# lui-meme de faux objets "etrangers", puis les retire. Il refuse de commencer si un nom
# est deja pris. A dure environ une minute et demie ; B a E, moins d'une minute.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
RACINE=$(cd "$(dirname "$0")/../.." && pwd); SQL=$RACINE/sql/05_normalization; TESTS=$RACINE/tests/validation
P=${APP_USER:?}; P=${P^^}
[ "${1:-}" = "$P" ] && [ $# -ge 2 ] || { sed -n '2,11p' "$0"; exit 2; }
shift
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
JETON_TEST=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
masquer() { sed "s/$JETON_TEST/<jeton>/g"; }
fichier() { ( cd "$1" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$P@//localhost/$SERVICE_BASE" "${@:2}" ) 2>&1 | masquer; return "${PIPESTATUS[0]}"; }
requete() {  # requete "<SQL>" : affiche le resultat, sans mise en page
  printf 'SET HEADING OFF PAGESIZE 0 FEEDBACK OFF LINESIZE 200 TAB OFF\nWHENEVER SQLERROR EXIT FAILURE\n%s\n' "$1" > "$T/q.sql"
  fichier "$T" @q.sql | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; /^$/d'; }
identite() { requete "SELECT object_type || ' ' || object_id FROM USER_OBJECTS WHERE object_name = '$1' AND object_type <> 'INDEX';"; }
noms_a5()  { requete "SELECT COUNT(*) FROM USER_OBJECTS WHERE object_name LIKE '%A5\\_%' ESCAPE '\\';"; }
verifier() { # verifier "<texte>" <obtenu> <attendu>
  if [ "$2" = "$3" ]; then echo "  OK    $1 : $2"; else echo "  ECART $1 : obtenu '$2', attendu '$3'"; exit 1; fi; }
preparer() { # registre, vue et tables de relecture, sans donnees
  fichier "$SQL" @a5_00_demarrer.sql "$P" "$JETON_TEST" | grep . && fichier "$SQL" @a5_01_creer_vue_plate.sql "$JETON_TEST" > /dev/null \
    && fichier "$SQL" @a5_04_tables_relecture.sql "$JETON_TEST" > /dev/null || { echo "  ECART preparation"; exit 1; }; }
nettoyer() { fichier "$SQL" @a5_99_nettoyer.sql "$P" "$JETON_TEST" > "$T/n"; CODE=$?; grep . "$T/n"; }
interrompre() { # interrompre <motif sed> <objet attendu> : tue SQL*Plus pendant a5_05
  rm -rf "$T/sql"; cp -r "$SQL" "$T/sql"; sed -i "$1" "$T/sql/a5_05_decomposer.sql"
  grep -q 'SLEEP' "$T/sql/a5_05_decomposer.sql" || { echo "  ECART pause absente"; exit 1; }
  ( cd "$T/sql" && exec sqlplus -L -s "$P@//localhost/$SERVICE_BASE" @a5_05_decomposer.sql "$JETON_TEST" ) < <(printf '"%s"\n' "$APP_USER_PASSWORD") > "$T/i" 2>&1 & local pid=$!
  for _ in $(seq 40); do [ "$(requete "SELECT COUNT(*) FROM USER_OBJECTS WHERE object_name = '$2'$3;")" = 1 ] && break; sleep 0.5; done
  kill -KILL $pid && wait $pid 2>/dev/null; echo "  SQL*Plus tue (KILL) pendant a5_05_decomposer.sql"; }

verifier "Objets dont le nom contient A5_ au depart" "$(noms_a5)" 0
fichier "$TESTS" @a5_etat.sql > "$T/avant"

for s in "$@"; do case "$s" in
A) echo; echo "=== A. Demonstration normale ==="
   JETON_A5=$T/jeton_a bash "$TESTS/executer_a5.sh" "$T/sortie" > "$T/a" 2>&1; CODE=$?
   grep -E 'Aucun nom|Propriete|RETIRE|objets retires|A L.IDENTIQUE|TOUS LES|TOUT EST|ARRET|ORA-' "$T/a"
   sed -n '/^=== A5, BCNF/,/^A5 BCNF :/p' "$T/a" | grep .
   verifier "Code de sortie" "$CODE" 0
   ( cd "$T/sortie" && cat EMPREINTE_STABLE ) ;;

B) echo; echo "=== B. Une table etrangere s'appelle deja A5_PANIER ==="
   requete "CREATE TABLE A5_PANIER AS SELECT LEVEL AS id, 'travail de quelqu''un d''autre' AS note FROM DUAL CONNECT BY LEVEL <= 3;"
   id=$(identite A5_PANIER); echo "  Table etrangere : $id, 3 lignes"
   JETON_A5=$T/jeton_b bash "$TESTS/executer_a5.sh" "$T/sortie_b" > "$T/b" 2>&1; CODE=$?
   grep -E 'DEJA PRIS|ORA-20|ARRET' "$T/b"
   verifier "Demonstration refusee, code" "$CODE" 1
   verifier "Meme objet" "$(identite A5_PANIER)" "$id"
   verifier "Lignes conservees" "$(requete "SELECT COUNT(*) FROM A5_PANIER WHERE note LIKE 'travail%';")" 3
   verifier "Seul objet A5_ du schema" "$(noms_a5)" 1
   requete "DROP TABLE A5_PANIER PURGE;" ;;

C) echo; echo "=== C. Un registre etranger s'appelle deja A5_REGISTRE ==="
   requete "CREATE TABLE A5_REGISTRE AS SELECT 'ffffffffffffffffffffffffffffffff' AS jeton, 0 AS ordre, 'SITE' AS nom, 'TABLE' AS type, 1 AS object_id, SYSDATE AS cree_le, 'x' AS empreinte_vue FROM DUAL;"
   id=$(identite A5_REGISTRE); echo "  Registre etranger : $id ; sa ligne designe la table SITE du projet"
   JETON_A5=$T/jeton_c bash "$TESTS/executer_a5.sh" "$T/sortie_c" > "$T/c" 2>&1; CODE=$?
   grep -E 'DEJA PRIS|ORA-20|ARRET' "$T/c"
   verifier "Demonstration refusee, code" "$CODE" 1
   echo "  Nettoyage lance directement, avec un autre jeton :"
   nettoyer
   verifier "Nettoyage refuse, code" "$([ $CODE != 0 ] && echo refus)" refus
   verifier "Registre etranger, meme objet" "$(identite A5_REGISTRE)" "$id"
   verifier "Sa ligne est conservee" "$(requete "SELECT COUNT(*) FROM A5_REGISTRE WHERE nom = 'SITE';")" 1
   verifier "Table SITE du projet, lignes" "$(requete "SELECT COUNT(*) FROM SITE;")" 4
   requete "DROP TABLE A5_REGISTRE PURGE;" ;;

D) echo; echo "=== D1. Interruption apres une creation inscrite ==="
   preparer
   interrompre 's/^@@a5_inscrire.sql AVANT A5_CLIENT_SOURCE TABLE$/EXEC DBMS_SESSION.SLEEP(15)/' A5_UQ_COURRIEL ""
   nettoyer
   verifier "Nettoyage complet, code" "$CODE" 0
   verifier "Objets A5_ restants" "$(noms_a5)" 0
   echo; echo "=== D2. Interruption entre la creation de A5_PANIER et son inscription ==="
   preparer
   interrompre 's/^@@a5_inscrire.sql APRES A5_PANIER TABLE$/EXEC DBMS_SESSION.SLEEP(15)/' A5_PANIER ""
   id=$(identite A5_PANIER)
   nettoyer
   verifier "Nettoyage partiel, refus signale" "$([ $CODE != 0 ] && echo refus)" refus
   verifier "A5_PANIER, origine non prouvee, conservee" "$(identite A5_PANIER)" "$id"
   verifier "Objets A5_ restants (A5_PANIER et le registre)" "$(noms_a5)" 2
   echo "  Le responsable du schema examine A5_PANIER, la supprime lui-meme, puis relance :"
   requete "DROP TABLE A5_PANIER PURGE;"; nettoyer
   verifier "Nettoyage termine, code" "$CODE" 0 ;;

E) echo; echo "=== E1. Objets de l'essai remplaces par d'autres, sous le meme nom ==="
   preparer
   ancien=$(identite A5_PLAT); vue=$(identite V_A5_COMMANDE_PLATE)
   requete "DROP TABLE A5_PLAT PURGE;
CREATE TABLE A5_PLAT AS SELECT LEVEL AS id, 'autre travail' AS note FROM DUAL CONNECT BY LEVEL <= 2;
CREATE OR REPLACE VIEW V_A5_COMMANDE_PLATE AS SELECT 'autre travail' AS note FROM DUAL;"
   nouveau=$(identite A5_PLAT)
   echo "  A5_PLAT : $ancien devient $nouveau"
   echo "  V_A5_COMMANDE_PLATE : $vue reste $(identite V_A5_COMMANDE_PLATE) (OR REPLACE garde l'OBJECT_ID)"
   nettoyer
   verifier "Nouvelle table conservee" "$(identite A5_PLAT)" "$nouveau"
   verifier "Ses lignes" "$(requete "SELECT COUNT(*) FROM A5_PLAT WHERE note = 'autre travail';")" 2
   verifier "Nouvelle vue conservee" "$(requete "SELECT note FROM V_A5_COMMANDE_PLATE;")" "autre travail"
   verifier "Objets A5_ restants, tous deux etrangers" "$(noms_a5)" 2
   requete "DROP TABLE A5_PLAT PURGE;
DROP VIEW V_A5_COMMANDE_PLATE;"
   echo; echo "=== E2. Vue supprimee puis recreee par quelqu'un d'autre, avec le meme texte ==="
   preparer
   details() { requete "SELECT object_id || ', creee a ' || TO_CHAR(created, 'HH24:MI:SS') FROM USER_OBJECTS WHERE object_name = 'V_A5_COMMANDE_PLATE';"; }
   echo "  Vue de l'essai  : $(details)"; sleep 2
   requete "DROP VIEW V_A5_COMMANDE_PLATE;
$(sed -n '/^CREATE VIEW/,/;/p' "$SQL/a5_01_creer_vue_plate.sql")"
   echo "  Vue recreee     : $(details)"
   nettoyer
   verifier "Vue recreee, conservee" "$(identite V_A5_COMMANDE_PLATE | cut -d' ' -f1)" VIEW
   requete "DROP VIEW V_A5_COMMANDE_PLATE;"
   echo; echo "=== E3. Objet de l'essai renomme par quelqu'un d'autre ==="
   preparer
   id=$(identite A5_COMPL_SITE); requete "ALTER TABLE A5_COMPL_SITE RENAME TO TABLE_RENOMMEE_ESSAI;"
   nettoyer
   verifier "Nettoyage partiel, refus signale" "$([ $CODE != 0 ] && echo refus)" refus
   verifier "Table renommee conservee" "$(identite TABLE_RENOMMEE_ESSAI)" "$id"
   requete "ALTER TABLE TABLE_RENOMMEE_ESSAI RENAME TO A5_COMPL_SITE;"; nettoyer
   verifier "Nom retabli, nettoyage termine, code" "$CODE" 0 ;;
*) echo "Scenario inconnu : $s"; exit 2 ;;
esac; done

echo; echo "=== Etat final ==="
verifier "Objets A5_ restants" "$(noms_a5)" 0
fichier "$TESTS" @a5_etat.sql > "$T/apres"; cat "$T/apres"
[ "$(cat "$T/avant")" = "$(cat "$T/apres")" ] || { echo "  ECART : l'etat du schema a change"; exit 1; }
echo "A5 PROPRIETE : SCENARIOS $* PASSES, SCHEMA IDENTIQUE AVANT ET APRES"
