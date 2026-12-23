# comptes.sh - comptes jetables des tests C4, C5 et C6. A charger apres avoir
# defini ACCES, le fichier local (lisible par le seul compte oracle) ou restent
# les mots de passe tires au hasard. Aucun n'est celui du compte du projet.
. /projet/sql/08_security/c6_saisie.sh
OUTILS=/projet/tests/outils

nouveau_mdp() { printf 'a%s' "$(head -c 60 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | cut -c1-24)"; }
mdp() { sed -n "s/^$1 //p" "$ACCES"; }
vider_acces() { : > "$ACCES"; chmod 600 "$ACCES"; }

proprietaire() {   # proprietaire <compte> : mot de passe aleatoire, puis ouverture
  local p t; p=$(nouveau_mdp)
  t=$(saisir "$p" admin @$OUTILS/definir_mdp.sql "$1") || { grep -vE '^$|^(Changing|New|Retype|Password) ' <<< "$t"; return 1; }
  printf '%s %s\n' "$1" "$p" >> "$ACCES"
}

# secrets_absents <texte>... : 0 si aucun n'apparait dans les textes SQL et l'audit
# d'Oracle. Un temoin ecrit juste avant doit, lui, etre retrouve.
secrets_absents() {
  local temoin="temoin_$(nouveau_mdp)" textes s
  printf "SELECT '%s' FROM DUAL;\n" "$temoin" | admin > /dev/null
  textes=$(admin @$OUTILS/textes_sql.sql </dev/null)
  grep -qF "$temoin" <<< "$textes" || { echo "ECART recherche inoperante : temoin introuvable"; return 1; }
  for s in "$@"; do
    [ -n "$s" ] || { echo "ECART secret a chercher vide"; return 1; }
    grep -qF -- "$s" <<< "$textes" && { echo "ECART secret retrouve dans V\$SQL ou l'audit"; return 1; }
  done
  echo "OK    $# secret(s) cherche(s) dans V\$SQL et l'audit, aucun retrouve (temoin retrouve)"
}
