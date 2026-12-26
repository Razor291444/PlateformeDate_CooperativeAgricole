#!/bin/bash
# 05_c6_creer_compte.sh <COMPTE> <ROLE>  (Ahmed Moubarak LAHLYAL - membre C)
# C6 : cree un compte metier utilisable, ou rien. A lancer sur le serveur Oracle
# par un administrateur (connexion locale / as sysdba).
#
#   1. saisie du mot de passe, deux fois, sans affichage ;
#   2. compte cree verrouille et sans droit, mot de passe defini par PASSWORD ;
#   3. authentification reelle, le compte n'ayant encore aucun droit ;
#   4. role accorde seulement si cette authentification reussit.
# Tout echec ou interruption retire le compte cree ici, et lui seul.
#
# CIBLE_VERIFICATION : identifiant de connexion de l'etape 3, si ce n'est pas
# //localhost/<base enfichable>.
#
# Pour un agent de site, le proprietaire du schema ajoute ensuite son site :
#   INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('<COMPTE>', <id_site>);
set -uo pipefail
cd "$(dirname "$0")"
. ./c6_saisie.sh

nom='^[A-Za-z][A-Za-z0-9_]{0,29}$'
if [ $# != 2 ] || ! [[ "$1" =~ $nom && "$2" =~ $nom ]]; then
  echo "Usage : bash 05_c6_creer_compte.sh <COMPTE> <ROLE>" >&2; exit 2
fi
compte=${1^^} role=${2^^} sortie="" fini=0
refuser() { echo "REFUS : $1. Aucun compte cree." >&2; exit 1; }

echo "Mot de passe de $compte (30 octets au plus sur 11g, sans guillemet double) :" >&2
IFS= read -rs secret       || refuser "saisie interrompue"
echo "Confirmation :" >&2
IFS= read -rs confirmation || refuser "saisie interrompue"
[ -n "$secret" ]                    || refuser "mot de passe vide"
[ "$secret" = "$confirmation" ]     || refuser "les deux saisies different"
# Oracle 11g accepte le guillemet double, mais SQL*Plus ne peut plus se connecter.
[[ "$secret" != *'"'* ]]            || refuser "guillemet double non pris en charge"
[[ "$secret" != *[[:cntrl:]]* ]]    || refuser "caractere de controle non pris en charge"
unset confirmation

numero() { sed -n 's/^Numero interne : *\([0-9][0-9]*\).*/\1/p' <<< "$sortie"; }
retirer() {   # n'agit que sur le compte cree par ce script (nom ET numero interne)
  [ $fini = 1 ] && return
  local n; n=$(numero)
  [ -n "$n" ] && admin @06_c6_finir_compte.sql "$compte" "$n" RETIRER "$role" </dev/null
}
trap retirer EXIT
trap 'echo "INTERRUPTION" >&2; exit 130' INT TERM HUP

sortie=$(saisir "$secret" admin @05_c6_creer_compte.sql "$compte" "$role"); code=$?
[ $code = 0 ] || { grep -vE '^$|^(Changing|New|Retype|Password) ' <<< "$sortie"; fini=1; exit 1; }   # deja retire par le script SQL

admin @06_c6_finir_compte.sql "$compte" "$(numero)" VERIFIER "$role" </dev/null || exit 1
reponse=$(authentifier "$compte" "$secret" "${CIBLE_VERIFICATION:+$compte@$CIBLE_VERIFICATION}")
unset secret
# ORA-01045 : mot de passe reconnu, seul le droit de se connecter manque encore.
if ! grep -q 'ORA-01045' <<< "$reponse"; then
  echo "REFUS : connexion impossible avec ce mot de passe ($(grep -oE '(ORA|SP2)-[0-9]+' <<< "$reponse" | head -1))." >&2
  exit 1
fi
admin @06_c6_finir_compte.sql "$compte" "$(numero)" ACTIVER "$role" </dev/null || exit 1
fini=1
