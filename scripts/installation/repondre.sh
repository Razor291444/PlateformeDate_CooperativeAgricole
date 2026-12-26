# repondre.sh  (Ahmed Moubarak LAHLYAL) - a charger avec ". repondre.sh"
#
# repondre <nombre> commande... : lance un script SQL*Plus qui demande des mots de passe
# (ACCEPT ... HIDE) et repond a chaque invite "Mot de passe NOM : " quand elle parait.
# Les secrets sont lus dans le tableau REPONSES, jamais mis dans la ligne de commande.
# Tout envoyer d'avance ne marche pas : SQL*Plus vide son entree apres une saisie masquee.
# PREMIER, s'il existe, est envoye tout de suite : mot de passe de connexion.
repondre() {
  local attendu=$1 n=0 vu="" ch entree sortie pid code; shift
  coproc DIALOGUE { "$@" 2>&1; }
  pid=$DIALOGUE_PID
  exec {entree}<&"${DIALOGUE[0]}" {sortie}>&"${DIALOGUE[1]}"
  eval "exec ${DIALOGUE[0]}<&- ${DIALOGUE[1]}>&-"
  [ -z "${PREMIER:-}" ] || printf '"%s"\n' "$PREMIER" >&"$sortie"
  while IFS= read -r -N 1 ch <&"$entree"; do
    printf '%s' "$ch"
    [ $n -lt "$attendu" ] || continue
    if [ "$ch" = $'\n' ]; then vu=""; else vu+=$ch; fi
    if [[ "$vu" =~ Mot\ de\ passe\ [A-Z_]+\ :\ $ ]]; then
      printf '%s\n' "${REPONSES[$n]}" >&"$sortie"; n=$((n+1)); vu=""; echo
      [ $n -lt "$attendu" ] || exec {sortie}>&-      # plus rien a envoyer
    fi
  done
  exec {entree}<&-; { exec {sortie}>&-; } 2>/dev/null
  wait "$pid"; code=$?
  [ $n = "$attendu" ] || { echo "ECHEC : $n mot(s) de passe demande(s) sur $attendu"; return 1; }
  return $code
}
