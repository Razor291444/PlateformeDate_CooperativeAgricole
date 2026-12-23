#!/bin/bash
# Dans un conteneur Oracle : change le mot de passe du compte du projet (APP_USER).
#   docker compose exec oracle    bash /outils/changer_mdp_projet.sh
#   docker compose exec oracle11g bash /outils/changer_mdp_projet.sh
# Donner le meme aux deux bases, le reporter dans .env (APP_USER_PASSWORD), puis
# relancer "docker compose up -d --wait oracle oracle11g". Les donnees restent.
#
# La saisie n'est pas affichee. Elle passe par la commande PASSWORD de SQL*Plus,
# jamais par un texte SQL, une ligne de commande ou un fichier.
set -uo pipefail
cd "$(dirname "$0")"
. /projet/sql/08_security/c6_saisie.sh
compte=${APP_USER^^}
refuser() { echo "REFUS : $1, rien n'est change." >&2; exit 1; }
echo "Nouveau mot de passe de $compte (12 a 30 lettres et chiffres, d'abord une lettre) :" >&2
IFS= read -rs nouveau      || refuser "saisie interrompue"
echo "Confirmation :" >&2
IFS= read -rs confirmation || refuser "saisie interrompue"
[ "$nouveau" = "$confirmation" ]                  || refuser "les deux saisies different"
[[ "$nouveau" =~ ^[A-Za-z][A-Za-z0-9]{11,29}$ ]]  || refuser "format non accepte"

if ! saisir "$nouveau" admin @changer_mdp_projet.sql "$compte" | grep -q '^Password changed'; then
  echo "ECHEC : Oracle a refuse le changement." >&2; exit 1
fi
reponse=$(authentifier "$compte" "$nouveau"); code=$?
if [ $code != 0 ] || grep -q 'ORA-' <<< "$reponse"; then
  echo "ECHEC : mot de passe change, mais connexion impossible. Recommencer." >&2; exit 1
fi
echo "OK : connexion de $compte reussie avec le nouveau mot de passe."
if [ "$nouveau" != "$APP_USER_PASSWORD" ]; then
  reponse=$(authentifier "$compte" "$APP_USER_PASSWORD")   # SQL*Plus rend 1 en cas de refus : c'est attendu
  if grep -q 'ORA-01017' <<< "$reponse"; then echo "OK : ancien mot de passe refuse (ORA-01017)."
  else echo "ECHEC : l'ancien mot de passe n'est pas refuse." >&2; exit 1; fi
fi
echo "Etape restante : reporter le nouveau mot de passe dans .env, puis docker compose up -d --wait."
