# c6_saisie.sh  (Ahmed Moubarak LAHLYAL - membre C)
# Fonctions communes a charger avec ". c6_saisie.sh" : administration et saisie
# d'un mot de passe sans le copier dans du SQL, une ligne de commande ou un fichier.
#
# La base visee vient de ORACLE_PDB_SID, sinon de SERVICE_BASE (docker/storage-data).
# Vide ou XE : pas de base enfichable (Oracle 11g).
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
PDB_ADMIN=${ORACLE_PDB_SID:-${SERVICE_BASE:-}}
[ "$PDB_ADMIN" = XE ] && PDB_ADMIN=""

admin() {   # admin @script [parametres] : SQL*Plus en SYSDBA, dans la bonne base
  if [ -n "$PDB_ADMIN" ]; then ORACLE_PDB_SID=$PDB_ADMIN sqlplus -s / as sysdba "$@"
  else sqlplus -s / as sysdba "$@"; fi
}

cible() { printf '%s' "$1${PDB_ADMIN:+@//localhost/$PDB_ADMIN}"; }

# saisir <secret> commande... : repond aux deux invites de la commande PASSWORD de
# SQL*Plus quand elles apparaissent, comme au clavier.
saisir() {
  local secret=$1 n=0 vu="" ch entree sortie pid; shift
  coproc SAISIE { "$@" 2>&1; }
  pid=$SAISIE_PID
  exec {entree}<&"${SAISIE[0]}" {sortie}>&"${SAISIE[1]}"
  eval "exec ${SAISIE[0]}<&- ${SAISIE[1]}>&-"
  while IFS= read -r -t 30 -n 1 -d '' ch <&"$entree"; do
    printf '%s' "$ch"; vu+=$ch
    if [[ "$vu" == *"assword: " ]] && [ $n -lt 2 ]; then
      printf '%s\n' "$secret" >&"$sortie"; n=$((n+1)); vu=""
    fi
  done
  exec {entree}<&- {sortie}>&-
  wait "$pid"
}

# authentifier <compte> <secret> [cible] : affiche la reponse d'Oracle a une vraie
# demande de connexion. Le secret est lu par SQL*Plus sur son entree standard.
authentifier() {
  printf '"%s"\n' "$2" | sqlplus -L -s "${3:-$(cible "$1")}" 2>&1
}
