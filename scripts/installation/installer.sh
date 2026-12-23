#!/bin/bash
# Installation complete du projet dans une base Oracle 26ai neuve (C8).
#
#   bash installer.sh prerequis    controles seuls, rien n'est modifie
#   bash installer.sh installer    installe tout ; refuse un schema non vide
#   bash installer.sh reprendre    continue apres un echec, a l'etape sure
#   bash installer.sh etat         etapes enregistrees dans la base
#   bash installer.sh verifier     controle une installation terminee
#
# Codes de retour : 0 reussi, 1 echec, 2 usage ou parametre, 3 deja installe,
# 4 reprise impossible : base neuve necessaire, celle-ci est laissee telle quelle.
#
# Variables (docker/integration les fournit) :
#   SERVICE_BASE        base enfichable, FREEPDB1
#   APP_USER            proprietaire du schema ; APP_USER_PASSWORD
#   MDP_<COMPTE>        mot de passe de chacun des six comptes metier
#   JOURNAL             dossier des journaux, /journal par defaut
#
# Trois roles : [admin] SYSDBA local, [proprietaire] APP_USER, [metier] aucun ici.
set -uo pipefail
RACINE=$(cd "$(dirname "$0")/../.." && pwd)
ICI=$RACINE/scripts/installation
SECURITE=$RACINE/sql/08_security
. "$SECURITE/c6_saisie.sh"
JOURNAL=${JOURNAL:-/journal}
P=${APP_USER:-COOP}; P=${P^^}
PREFIXE=ROLE_COOP
COMPTES="ANALYSTE_COOP:ANALYSTE AGENT_ANGERS:AGENT_SITE AGENT_LAVAL:AGENT_SITE AGENT_LE_MANS:AGENT_SITE
         OPERATEUR_COOP:OPERATEUR AUDITEUR_COOP:AUDITEUR"

# Mot de passe du proprietaire par l'entree standard, pas sur la ligne de commande.
proprietaire() {   # proprietaire <dossier> @script [parametres]
  local dossier=$1; shift
  ( cd "$RACINE/$dossier" && printf '"%s"\n' "$APP_USER_PASSWORD" | sqlplus -L -s "$(cible "$P")" "$@" )
}
administrateur() { local dossier=$1; shift; ( cd "$RACINE/$dossier" && admin "$@" </dev/null ); }
# SQL*Plus rend 0 quand son entree se termine trop tot : la sortie est lue aussi.
ERREURS='^(ORA|SP2|PLS|LRM|SQL\*Loader)-[0-9]+|compilation errors|^ECART|^ECHEC|^REFUS|^Enter value'
controler() {   # controler commande... : affiche sa sortie, echoue sur code ou message
  local s code; s=$("$@" 2>&1); code=$?
  [ -z "$s" ] || printf '%s\n' "$s"
  [ $code = 0 ] && ! grep -qE "$ERREURS" <<< "$s"
}
suivre() { controler proprietaire scripts/installation @suivi.sql "$@"; }

# --- Etapes. Chacune ecrit dans son journal et rend 0 seulement si tout a reussi.
e_schema()      { proprietaire sql/01_schema @01_schema_oracle.sql && proprietaire tests/validation @oracle_verify_schema.sql; }
e_staging()     { proprietaire sql/02_loading @01_create_staging.sql; }
e_csv() {
  local d f; d=$(mktemp -d) || return 1
  cd "$d" || return 1
  for f in fermes clients paniers commandes; do
    # Sous Windows, Git extrait ces fichiers en CRLF : retour chariot retire.
    tr -d '\r' < "$RACINE/loader/$f.ctl" > "$f.ctl"; tr -d '\r' < "$RACINE/data/raw/$f.csv" > "$f.csv"
    # "//hote/service" serait lu comme un mot de passe dans userid : base par TWO_TASK.
    printf '%s\n' "$APP_USER_PASSWORD" | TWO_TASK="//localhost/$SERVICE_BASE" sqlldr userid="$P" control="$f.ctl" data="$f.csv" \
        log="$f.log" bad="$f.bad" silent=header,feedback \
      || { echo "ECHEC SQL*Loader : $f"; tail -20 "$f.log"; return 1; }
    echo "$f.csv :$(grep 'successfully loaded' "$f.log" | tr -s ' ')$(grep 'not loaded due to data' "$f.log" | tr -s ' ')"
    [ ! -s "$f.bad" ] || { echo "ECHEC : lignes refusees dans $f.bad"; return 1; }
    : > "$f.csv"      # pas de copie des donnees clients laissee dans /tmp
  done
}
# Titres "PROMPT --- ... ---" de deux scripts de Yasmine : SQL*Plus lit le tiret final
# comme une suite de ligne et avale le debut du SELECT. Ces tirets sont retires dans une
# copie temporaire ; le fichier du depot n'est pas modifie.
lecture() {   # lecture <script du depot>
  local copie; copie=$(mktemp /tmp/lecture_XXXXXX.sql) || return 1
  tr -d '\r' < "$RACINE/$1" | sed -E 's/^(PROMPT .*[^ -]) *-+$/\1/' > "$copie"
  proprietaire sql @"$copie"
}
# Sans index, le resume des rejets relit STG_PANIERS pour chaque commande (6 min) :
# index temporaire, retire aussitot.
e_audit() {
  proprietaire scripts/installation @index_staging.sql CREATE && lecture sql/02_loading/02_audit_rejets.sql \
    && proprietaire scripts/installation @index_staging.sql DROP
}
e_cible()       { proprietaire sql/02_loading @03_load_target.sql; }
e_controles() {
  local r=$RACINE/data/rejected/commandes_rejetees.csv n=() f
  for f in fermes clients paniers commandes; do n+=($(( $(tr -d '\r' < "$RACINE/data/raw/$f.csv" | grep -c .) - 1 ))); done
  n+=($(( $(tr -d '\r' < "$r" | grep -c .) - 1 )) "$(awk -F, 'NR > 1 { s += $1 } END { printf "%d", s }' "$r")")
  lecture sql/02_loading/04_verify.sql && proprietaire sql/03_queries @C1_C9_controle.sql \
    && proprietaire sql/03_queries @10_requetes_metier.sql \
    && proprietaire scripts/installation @controles_chargement.sql "${n[@]}"
}
e_c1c2()        { proprietaire sql/06_transactions @00_installer_c1_c2.sql; }
e_c3()          { proprietaire sql/06_transactions @08_installer_c3.sql; }
# Roles et comptes : le resultat reel est relu avant de declarer l'etape reussie.
securite()      { administrateur scripts/installation @noms_securite.sql "$@"; }
e_roles()       { administrateur sql/08_security @01_c6_roles.sql $PREFIXE && securite ROLES "$(noms 9)" x; }
e_vues()        { proprietaire sql/08_security @02_c6_vues.sql; }
e_privileges()  { proprietaire sql/08_security @03_c6_privileges.sql $PREFIXE; }
e_regles()      { proprietaire sql/08_security @10_c7_politiques.sql; }
e_compte() {
  local v=MDP_$1
  printf '%s\n%s\n' "${!v}" "${!v}" | bash "$SECURITE/05_c6_creer_compte.sh" "$1" "${PREFIXE}_$2" 2>&1 \
    && securite COMPTE "$1" "${PREFIXE}_$2"
}
e_sites()       { proprietaire scripts/installation @comptes_sites.sql; }
e_politiques() {   # une activation interrompue est d'abord retiree, elle seule
  [ -n "$(statut 20)" ] && { administrateur sql/08_security @13_c7_desactiver.sql "$P" || return 1; }
  administrateur sql/08_security @11_c7_activer.sql "$P"
}
e_verifier() {
  administrateur scripts/installation @verifier.sql "$P" && administrateur sql/08_security @04_c6_verifier.sql "$P" $PREFIXE \
    && administrateur sql/08_security @12_c7_verifier.sql "$P" \
    && proprietaire sql/06_transactions @05_verifier_c1_c2.sql && proprietaire sql/06_transactions @07_verifier_c3.sql
}

# numero|libelle|compte|reprise|fonction. Reprise d'une etape non reussie :
#   oui   rejouable, meme apres des effets partiels
#   <n>   rejouable a partir de l'etape n
#   non   jamais          vide  seulement si rien n'est charge
#   noms  seulement si aucun des roles ou comptes de l'etape n'existe
ETAPES=("1|Schema de Ruben|proprietaire|non|e_schema"
        "2|Staging de Yasmine|proprietaire|oui|e_staging"
        "3|Chargement des quatre CSV|proprietaire|2|e_csv"
        "4|Audit des rejets|proprietaire|oui|e_audit"
        "5|Transformation vers les tables cibles|proprietaire|vide|e_cible"
        "6|Controles du chargement, C1 a C9|proprietaire|oui|e_controles"
        "7|C1-C2 : audit, sequences, package|proprietaire|oui|e_c1c2"
        "8|C3 : trigger de capacite|proprietaire|oui|e_c3"
        "9|C6 : roles|admin|noms|e_roles"
        "10|C6 : vues et COMPTE_SITE|proprietaire|oui|e_vues"
        "11|C6 : privileges|proprietaire|oui|e_privileges"
        "12|C7 : regles de securite|proprietaire|oui|e_regles")
n=13; for c in $COMPTES; do ETAPES+=("$n|Compte ${c%:*}|admin|noms|e_compte ${c%:*} ${c#*:}"); n=$((n+1)); done
ETAPES+=("19|Sites autorises des comptes|proprietaire|oui|e_sites"
         "20|C7 : activation des politiques|admin|oui|e_politiques"
         "21|Verification finale|admin et proprietaire|oui|e_verifier")

prerequis() {
  local f c v manque=0
  for f in sql/01_schema/01_schema_oracle.sql sql/02_loading/03_load_target.sql sql/06_transactions/00_installer_c1_c2.sql \
           sql/08_security/11_c7_activer.sql loader/commandes.ctl data/raw/commandes.csv data/rejected/commandes_rejetees.csv; do
    [ -s "$RACINE/$f" ] || { echo "Fichier absent : $f"; manque=1; }
  done
  for v in SERVICE_BASE APP_USER_PASSWORD $(for c in $COMPTES; do echo "MDP_${c%:*}"; done); do
    if [ -z "${!v:-}" ]; then echo "Variable absente : $v"; manque=1
    elif [[ "$v" == MDP_* && $(printf '%s' "${!v}" | wc -m) -lt 12 ]]; then echo "Mot de passe de moins de 12 caracteres : $v"; manque=1; fi
  done
  { mkdir -p "$JOURNAL" && touch "$JOURNAL/.essai"; } 2>/dev/null || { echo "Dossier de journal non modifiable : $JOURNAL"; manque=1; }
  [ $manque = 0 ] || return 2
  return 0
}
base_neuve() {
  local liste; liste=$(for c in $COMPTES; do printf '%s,' "${c%:*}"; done)
  controler administrateur scripts/installation @prerequis.sql "$P" $PREFIXE "${liste%,}" \
    && controler proprietaire scripts/installation @privileges_proprietaire.sql
}
statut() { sed -n "s/^$1 //p" <<< "$SUIVI"; }

noms() {   # noms <etape> : roles ou comptes qu'elle cree
  local c n=13
  if [ "$1" = 9 ]; then echo "${PREFIXE}_ANALYSTE,${PREFIXE}_AGENT_SITE,${PREFIXE}_OPERATEUR,${PREFIXE}_AUDITEUR"; return; fi
  for c in $COMPTES; do [ $n = "$1" ] && echo "${c%:*}"; n=$((n+1)); done
}
# obstacle <etape> <libelle> <reprise> : explique pourquoi une etape non reussie ne
# peut pas etre rejouee. Rend 1 s'il n'y a pas d'obstacle. Lecture seule.
obstacle() {
  local s
  case "$3" in
    non) echo "l'etape $1 ($2) valide chaque CREATE ; elle ne se reprend pas." ;;
    vide) # 03_load_target.sql valide une partie du travail avant COMMANDE (ALTER TRIGGER).
      s=$(printf 'SELECT COUNT(*) FROM SITE;\nEXIT\n' > /tmp/site.sql; proprietaire scripts/installation @/tmp/site.sql | tr -dc '0-9')
      [ "$s" = 0 ] && return 1
      echo "l'etape $1 ($2) a deja charge des lignes." ;;
    noms) # CREATE ROLE et CREATE USER sont valides aussitot. Un nom ou un statut DEBUT
          # ne prouve pas que l'objet vient d'ici : rien n'est reutilise.
      if ! s=$(controler securite LISTER "$(noms "$1")" x) || ! grep -q ', presents : ' <<< "$s"; then
        echo "les noms de l'etape $1 ($2) n'ont pas pu etre controles."; grep -E "$ERREURS" <<< "$s" | sed 's/^/    /'; return 0
      fi
      grep -q ', presents : 0$' <<< "$s" && return 1
      echo "l'etape $1 ($2) n'est pas enregistree comme reussie, mais au moins un de ses noms existe deja :"
      grep '^PRESENT' <<< "$s" | sed 's/^/    /'
      echo "  Leur origine n'est pas prouvee." ;;
    *) return 1 ;;
  esac
}
base_neuve_requise() {   # base_neuve_requise <explication>
  echo "REFUS : $1"
  echo "  Rien n'est modifie ni supprime. Garder cette base pour le diagnostic et installer"
  echo "  dans une base neuve, avec un autre projet Compose et un autre port :"
  echo "    docker/integration/README.md, section \"Apres un refus de reprise\""
}

conserver() { { date '+--- %d/%m/%Y %H:%M:%S UTC, mode '"$MODE" >&3; tee -a /dev/fd/3; } 3>>"$JOURNAL/installation.log"; }

executer() {   # executer <premiere etape>
  local e num lib qui rep fonc log code raison t0 total=${#ETAPES[@]} debut=$SECONDS
  for e in "${ETAPES[@]}"; do
    IFS='|' read -r num lib qui rep fonc <<< "$e"
    [ "$num" -ge "$1" ] || continue
    if [ "$(statut "$num")" = OK ] && [ "$num" != 21 ] && [ "$num" -gt "$1" ]; then continue; fi
    log=$(printf '%s/%02d_%s.log' "$JOURNAL" "$num" "$(tr -cs 'A-Za-z0-9' '_' <<< "$lib" | sed 's/_$//')")
    suivre DEBUT "$num" "$lib" > "$JOURNAL/suivi.log" 2>&1 || { echo "ECHEC : suivi impossible"; cat "$JOURNAL/suivi.log"; return 1; }
    t0=$SECONDS
    ( $fonc ) > "$log" 2>&1; code=$?
    if [ $code = 0 ] && grep -qE "$ERREURS" "$log"; then code=99; fi
    if [ $code != 0 ]; then
      suivre ECHEC "$num" x > /dev/null 2>&1
      printf '[%2d/%d] %-42s %-22s ECHEC\n' "$num" "$total" "$lib" "[$qui]"
      grep -E "$ERREURS" "$log" | grep -v ORA-06512 | head -8 | sed 's/^/        /'
      echo "Installation arretee a l'etape $num. Journal : $log"
      if raison=$(obstacle "$num" "$lib" "$rep"); then base_neuve_requise "$raison"; return 4; fi
      echo "Corriger la cause, puis : bash installer.sh reprendre"
      return 1
    fi
    suivre OK "$num" x > /dev/null 2>&1 || { echo "ECHEC : suivi impossible"; return 1; }
    printf '[%2d/%d] %-42s %-22s OK  %3d s\n' "$num" "$total" "$lib" "[$qui]" $((SECONDS-t0))
  done
  grep -hE 'controles sont passes|^C6 matrice|^C7 politiques' "$JOURNAL"/06_*.log "$JOURNAL"/21_*.log | sed 's/^/        /'
  echo "INSTALLATION TERMINEE en $((SECONDS-debut)) s. Schema $P, journaux dans $JOURNAL."
}

MODE=${1:-}
case "$MODE" in prerequis|installer|reprendre|etat|verifier) ;; *) sed -n '2,20p' "$0"; exit 2 ;; esac
[ $# = 1 ] || { echo "Un seul argument attendu"; exit 2; }
if [ "${SERVICE_BASE:-}" = XE ]; then
  echo "REFUS : Oracle 11g XE. C7 n'y existe pas ; ce lanceur vise Oracle 26ai, la version du kit."; exit 2
fi
prerequis || exit 2
SUIVI=$(suivre LIRE 0 x) || { echo "$SUIVI"; echo "ECHEC : connexion de $P ou lecture du suivi impossible"; exit 1; }
SUIVI=$(sed -n 's/^etape=//p' <<< "$SUIVI")
fini=0; [ "$(statut 21)" = OK ] && ! grep -qvE ' OK$' <<< "$SUIVI" && fini=1

case "$MODE" in
  etat)
    [ -n "$SUIVI" ] || { echo "Aucune installation suivie dans $P."; exit 0; }
    for e in "${ETAPES[@]}"; do IFS='|' read -r num lib qui _ <<< "$e"
      printf '%2d  %-42s %-22s %s\n' "$num" "$lib" "[$qui]" "$(s=$(statut "$num"); echo "${s:-a faire}")"; done ;;
  verifier)
    e_verifier > "$JOURNAL/verification.log" 2>&1; code=$?
    grep -E '^(OK|ECART|INFO|ORA)|^===|^Installation|^C[67]' "$JOURNAL/verification.log"
    [ $code = 0 ] && ! grep -qE "$ERREURS" "$JOURNAL/verification.log" || { echo "VERIFICATION : ECHEC"; exit 1; }
    echo "VERIFICATION : conforme." ;;
  prerequis) base_neuve 2>&1 | conserver; exit "${PIPESTATUS[0]}" ;;
  installer)
    if [ $fini = 1 ]; then echo "DEJA INSTALLE : les 21 etapes sont terminees dans $P. Rien n'est modifie."; exit 3; fi
    if [ -n "$SUIVI" ]; then echo "REFUS : installation commencee dans $P, etape $(grep -vE ' OK$' <<< "$SUIVI" | head -1). Utiliser : reprendre."; exit 1; fi
    base_neuve > "$JOURNAL/prerequis.log" 2>&1 || { cat "$JOURNAL/prerequis.log"; echo "REFUS : prerequis non satisfaits, rien n'est modifie."; exit 1; }
    suivre CREER 0 x || exit 1
    executer 1 2>&1 | conserver; exit "${PIPESTATUS[0]}" ;;
  reprendre)
    [ -n "$SUIVI" ] || { echo "REFUS : aucune installation commencee dans $P. Utiliser : installer."; exit 1; }
    if [ $fini = 1 ]; then echo "DEJA INSTALLE : les 21 etapes sont terminees dans $P. Rien n'est modifie."; exit 3; fi
    # Avant toute action : roles et comptes de toutes les etapes restantes, meme jamais
    # commencees (homonyme etranger), et obstacle de l'etape interrompue.
    premiere=""
    for e in "${ETAPES[@]}"; do
      IFS='|' read -r num lib qui rep fonc <<< "$e"
      s=$(statut "$num"); [ "$s" = OK ] && continue
      if [ "$rep" = noms ] || [ -n "$s" ]; then
        if raison=$(obstacle "$num" "$lib" "$rep"); then base_neuve_requise "$raison" 2>&1 | conserver; exit 4; fi
      fi
      if [ -z "$premiere" ]; then
        premiere=$num; [[ -n "$s" && "$rep" =~ ^[0-9]+$ ]] && premiere=$rep
      fi
    done
    echo "Reprise a l'etape $premiere."
    executer "$premiere" 2>&1 | conserver; exit "${PIPESTATUS[0]}" ;;
esac
