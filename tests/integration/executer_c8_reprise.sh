#!/bin/bash
# Reprise de l'installation apres de vraies interruptions (correctif C8).
#
#   bash executer_c8_reprise.sh tout        prepare les bases puis joue A a F
#   bash executer_c8_reprise.sh synthese    relance "reprendre" sur les cas A et B
#
# A LANCER DANS UN PROJET COMPOSE D'ESSAI, sur une base neuve (voir README.md). Refuse
# une base ou une installation existe deja. Ne supprime aucune base.
#
# Les bases clonees s'installent au perimetre coeur, sans L5 a L7 : les scripts d'Amine
# nomment FREEPDB1. Cette derniere va jusqu'au perimetre complet.
# Chaque scenario a sa propre base enfichable, clonee de FREEPDB1. L'installeur n'a
# aucun mode de test : c8_pause.sql arrete la session Oracle a un instant precis, puis
# l'installeur est tue par KILL. La table de suivi n'est jamais modifiee a la main.
set -uo pipefail
cd "$(dirname "$0")"
RACINE=$(cd ../.. && pwd)
I=$RACINE/scripts/installation/installer.sh
umask 077
mkdir -p /tmp/c8r
ACCES=/tmp/c8r/acces
. ../outils/comptes.sh
unset ORACLE_PDB_SID
ko=0 nb=0

constat() { nb=$((nb+1)); if [ "$1" = 0 ]; then echo "OK    $2"; else ko=$((ko+1)); echo "ECART $2"; fi; }
sys()     { local b=$1; shift; PDB_ADMIN=$b admin "$@" </dev/null; }
requete() { printf 'SET HEADING OFF FEEDBACK OFF PAGESIZE 0\n%s\nEXIT\n' "$2" | ORACLE_PDB_SID=$1 sqlplus -s / as sysdba | tr -d '[:space:]'; }
etat()    { sys "$1" @c8_securite_etat.sql; }
installeur() {   # installeur <base> <mode> [VARIABLE=valeur...] : comme un utilisateur
  local b=$1 m=$2; shift 2
  env SERVICE_BASE="$b" JOURNAL="/tmp/c8r/$b" "$@" bash "$I" "$m"
}
essayer() {   # essayer <code attendu> <base> <mode> [VARIABLE=valeur...]
  local attendu=$1; shift
  echo "\$ installer.sh $2      (base $1)"
  s=$(installeur "$@" 2>&1); code=$?
  sed 's/^/  | /' <<< "$s"; constat $([ $code = "$attendu" ]; echo $?) "code de retour $code"
}
contient() { constat $(grep -qF -- "$1" <<< "$s"; echo $?) "message : $1"; }
sans()     { constat $(grep -qE "$1" <<< "$s"; [ $? = 1 ]; echo $?) "$2"; }
identique() { constat $([ -n "$1" ] && [ "$1" = "$2" ]; echo $?) "$3"; }

# interrompre <base> <mode> <pause> <etape> : pose la pause, lance l'installeur, attend
# que la session soit arretee, tue l'installeur et ses SQL*Plus, ferme la session.
interrompre() {
  local b=$1 m=$2 p=$3 e=$4 pid i vu=0
  if [ "$m" = reprendre ] || [ "$p" = ROLE ]; then sys "$b" @c8_pause.sql POSER "$p" "$e" || return 1; fi
  echo "\$ installer.sh $m      (base $b), tue par KILL : pause $p $e"
  set -m; installeur "$b" "$m" > "/tmp/c8r/$b.sortie" 2>&1 & pid=$!; set +m
  for i in $(seq 1 900); do
    if [ "$p" = CSV ]; then
      [ "$(requete "$b" "SELECT COUNT(*) FROM V\$SESSION WHERE program LIKE 'sqlldr%';")" = 1 ] && { vu=1; break; }
    elif [ "$m" = installer ] && [ $i -lt 100 ] && [ "$(requete "$b" "SELECT COUNT(*) FROM DBA_TRIGGERS WHERE trigger_name='C8_PAUSE';")" = 0 ]; then
      # La table de suivi n'existe qu'une fois l'installation commencee.
      sys "$b" @c8_pause.sql POSER "$p" "$e" > /dev/null 2>&1
    elif [ "$(requete "$b" "SELECT COUNT(*) FROM V\$SESSION WHERE event = 'PL/SQL lock timer' AND state = 'WAITING' AND type = 'USER';")" != 0 ]; then vu=1; break; fi
    kill -0 $pid 2>/dev/null || break
    sleep 0.1
  done
  tuer $pid; wait $pid 2>/dev/null
  fermer "$b"; sys "$b" @c8_pause.sql OTER x x
  sed 's/^/  | /' "/tmp/c8r/$b.sortie"
  constat $([ $vu = 1 ]; echo $?) "installeur tue pendant la pause $p $e"
  [ $vu = 1 ]
}
tuer() {   # KILL au groupe de processus de l'installeur, sauf les serveurs Oracle. Tout est
  # d'abord fige (STOP) : aucun processus ne reagit a la mort d'un autre.
  local signal f pid comm reste groupe=$1
  for signal in STOP KILL; do
    for f in /proc/[0-9]*/stat; do
      { read -r pid reste < "$f"; } 2>/dev/null || continue    # processus deja termine
      comm=${reste#(}; comm=${comm%%)*}; set -- ${reste##*) }
      [ "${3:-}" = "$groupe" ] || continue
      [[ "$comm" == oracle* ]] || kill -$signal "$pid" 2>/dev/null
    done
  done
}
fermer() {   # sessions laissees par l'installeur tue
  printf "SET FEEDBACK OFF\nBEGIN FOR x IN (SELECT sid, serial# FROM V\$SESSION WHERE type = 'USER' AND sid <> SYS_CONTEXT('USERENV','SID') AND (program LIKE 'sqlplus%%' OR program LIKE 'sqlldr%%')) LOOP BEGIN EXECUTE IMMEDIATE 'ALTER SYSTEM KILL SESSION ''' || x.sid || ',' || x.serial# || ''' IMMEDIATE'; EXCEPTION WHEN OTHERS THEN NULL; END; END LOOP; END;\n/\nEXIT\n" \
    | ORACLE_PDB_SID=$1 sqlplus -s / as sysdba
  local i; for i in $(seq 1 100); do
    [ "$(requete "$1" "SELECT COUNT(*) FROM V\$SESSION WHERE type='USER' AND program LIKE 'sql%' AND status <> 'KILLED' AND sid <> SYS_CONTEXT('USERENV','SID');")" = 0 ] && return; sleep 0.1; done
}
cloner() {   # cloner <base>... : copies de FREEPDB1, laissees pour le diagnostic
  local b; { echo "WHENEVER SQLERROR EXIT FAILURE"
    echo "ALTER PLUGGABLE DATABASE FREEPDB1 CLOSE IMMEDIATE;"; echo "ALTER PLUGGABLE DATABASE FREEPDB1 OPEN READ ONLY;"
    for b in "$@"; do echo "CREATE PLUGGABLE DATABASE $b FROM FREEPDB1 FILE_NAME_CONVERT = ('/FREEPDB1/', '/$b/');"; echo "ALTER PLUGGABLE DATABASE $b OPEN;"; done
    echo "ALTER PLUGGABLE DATABASE FREEPDB1 CLOSE IMMEDIATE;"; echo "ALTER PLUGGABLE DATABASE FREEPDB1 OPEN;"
    echo "ALTER SYSTEM REGISTER;"; echo EXIT; } | sqlplus -s / as sysdba > /tmp/c8r/clone.log || { cat /tmp/c8r/clone.log; exit 1; }
  local i; for b in FREEPDB1 "$@"; do for i in $(seq 1 100); do
    [ "$(connexion "$b" COOP "$APP_USER_PASSWORD")" = COOP ] && continue 2; sleep 0.3; done
    echo "ECHEC : base $b injoignable"; exit 1; done
  echo "Bases clonees : $*"
}
printf 'SELECT USER FROM DUAL;\nEXIT\n' > /tmp/c8r/qui.sql
connexion() { printf '"%s"\n' "$3" | sqlplus -L -s "$2@//localhost/$1" @/tmp/c8r/qui.sql 2>&1 | grep -oE 'ORA-[0-9]+|^'"$2" | head -1; }
titre() { echo; echo "################ $*"; }
etranger() {   # etranger <base> <compte> : homonyme avec son propre mot de passe et ses droits
  printf 'CREATE USER %s IDENTIFIED EXTERNALLY ACCOUNT LOCK;\nEXIT\n' "$2" | ORACLE_PDB_SID=$1 sqlplus -s / as sysdba > /dev/null
  PDB_ADMIN=$1 proprietaire "$2" > /dev/null || return 1
  printf 'GRANT CREATE SESSION, CREATE TABLE TO %s;\nEXIT\n' "$2" | ORACLE_PDB_SID=$1 sqlplus -s / as sysdba > /dev/null
}

cas_a() {
  titre "A. Arret apres la creation du premier role (etape 9)"
  interrompre C8_A reprendre ROLE x; avant=$(etat C8_A); echo "$avant"
  constat $([ "$(grep -c ' role ' <<< "$avant")" = 1 ]; echo $?) "un seul role cree, etape 9 non reussie"
  essayer 4 C8_A reprendre; contient "ROLE_COOP_ANALYSTE"; contient "base neuve"; sans '^\[' "aucune etape executee"
  apres=$(etat C8_A); echo "$apres"; identique "$avant" "$apres" "roles et suivi identiques avant et apres"
}
cas_a2() {
  titre "A2. Erreur Oracle apres la creation du premier role, installeur non tue (etape 9)"
  sys C8_A2 @c8_pause.sql POSER ERREUR x
  essayer 4 C8_A2 reprendre; contient "ORA-20909"; contient "ROLE_COOP_ANALYSTE"; contient "base neuve"
  sans '^\[1[0-9]' "aucune etape apres la 9"; sys C8_A2 @c8_pause.sql OTER x x; avant=$(etat C8_A2); echo "$avant"
  constat $(grep -q 'non reussies : 9 ECHEC' <<< "$avant"; echo $?) "etape 9 enregistree en echec"
  essayer 4 C8_A2 reprendre; identique "$avant" "$(etat C8_A2)" "roles et suivi identiques avant et apres"
}
cas_b() {
  titre "B1. Compte cree et actif, succes non enregistre (etape 13)"
  interrompre C8_B1 reprendre APRES 13; avant=$(etat C8_B1); echo "$avant"
  constat $(grep -q 'compte ANALYSTE_COOP .*OPEN.*\[ROLE_COOP_ANALYSTE\]' <<< "$avant"; echo $?) "compte ouvert avec son role, etape 13 non reussie"
  autre=$(nouveau_mdp)
  essayer 4 C8_B1 reprendre "MDP_ANALYSTE_COOP=$autre"; contient "compte ANALYSTE_COOP"; sans '^\[' "aucune etape executee"
  apres=$(etat C8_B1); echo "$apres"; identique "$avant" "$apres" "compte, droits, mot de passe et suivi identiques"
  constat $([ "$(connexion C8_B1 ANALYSTE_COOP "$MDP_ANALYSTE_COOP")" = ANALYSTE_COOP ]; echo $?) "mot de passe d'origine toujours accepte"
  constat $([ "$(connexion C8_B1 ANALYSTE_COOP "$autre")" = ORA-01017 ]; echo $?) "autre mot de passe donne a la reprise : refuse (ORA-01017)"

  titre "B2. Compte cree, encore verrouille et sans role (etape 13)"
  interrompre C8_B2 reprendre COMPTE x; avant=$(etat C8_B2); echo "$avant"
  constat $(grep -q 'compte ANALYSTE_COOP .*LOCKED.*\[\]' <<< "$avant"; echo $?) "compte verrouille sans droit, etape 13 non reussie"
  essayer 4 C8_B2 reprendre; contient "compte ANALYSTE_COOP"; sans '^\[' "aucune etape executee"
  apres=$(etat C8_B2); echo "$apres"; identique "$avant" "$apres" "compte et suivi identiques avant et apres"
}
cas_c() {
  titre "C1. Role etranger, avant toute installation"
  printf 'CREATE ROLE ROLE_COOP_OPERATEUR;\nGRANT CREATE TABLE TO ROLE_COOP_OPERATEUR;\nEXIT\n' | ORACLE_PDB_SID=C8_C1 sqlplus -s / as sysdba > /dev/null
  avant=$(etat C8_C1); echo "$avant"
  essayer 1 C8_C1 installer; contient "ORA-20904"; contient "ROLE_COOP_OPERATEUR"
  apres=$(etat C8_C1); identique "$avant" "$apres" "role etranger identique, avec son droit CREATE TABLE"
  constat $([ "$(requete C8_C1 "SELECT COUNT(*) FROM DBA_OBJECTS WHERE owner='COOP';")" = 0 ]; echo $?) "schema COOP toujours vide"

  titre "C2. Compte etranger AGENT_LAVAL, cree pendant l'arret (etape 15 jamais commencee)"
  etranger C8_C2 AGENT_LAVAL; avant=$(etat C8_C2); echo "$avant"
  essayer 4 C8_C2 reprendre; contient "compte AGENT_LAVAL"; sans '^\[' "aucune etape executee, meme avant la 15"
  apres=$(etat C8_C2); echo "$apres"; identique "$avant" "$apres" "compte etranger, droits et mot de passe identiques"
  constat $([ "$(connexion C8_C2 AGENT_LAVAL "$(mdp AGENT_LAVAL)")" = AGENT_LAVAL ]; echo $?) "le compte etranger se connecte toujours avec son mot de passe"
  constat $([ "$(connexion C8_C2 AGENT_LAVAL "$MDP_AGENT_LAVAL")" = ORA-01017 ]; echo $?) "le mot de passe du projet ne lui a pas ete donne"

  titre "C3. Role etranger, cree pendant l'arret (etape 9 jamais commencee)"
  printf 'CREATE ROLE ROLE_COOP_AUDITEUR;\nGRANT CREATE TABLE TO ROLE_COOP_AUDITEUR;\nEXIT\n' | ORACLE_PDB_SID=C8_C3 sqlplus -s / as sysdba > /dev/null
  avant=$(etat C8_C3); echo "$avant"
  essayer 4 C8_C3 reprendre; contient "ROLE_COOP_AUDITEUR"; sans '^\[' "aucune etape executee"
  s=$(sys C8_C3 @"$RACINE/scripts/installation/noms_securite.sql" COMPTE ROLE_COOP_AUDITEUR ROLE_COOP_AUDITEUR 2>&1)
  contient "ORA-20908"      # controle fait avant de declarer une etape 9 ou 13 a 18 reussie
  apres=$(etat C8_C3); identique "$avant" "$apres" "role etranger et suivi identiques"
}
cas_f() {
  titre "F1. Schema cree, succes non enregistre (etape 1)"
  interrompre C8_F1 installer APRES 1
  essayer 4 C8_F1 reprendre; contient "l'etape 1"; sans '^\[' "aucune etape executee"
  titre "F2. Donnees chargees, succes non enregistre (etape 5)"
  interrompre C8_F5 reprendre APRES 5; avant=$(requete C8_F5 "SELECT COUNT(*) FROM COOP.COMMANDE;")
  essayer 4 C8_F5 reprendre; contient "l'etape 5"; sans '^\[' "aucune etape executee"
  identique "$avant" "$(requete C8_F5 "SELECT COUNT(*) FROM COOP.COMMANDE;")" "COMMANDE toujours a $avant lignes"
}
rejouer() {   # rejouer <etape>... : tous les effets presents, succes non enregistre
  local e; for e in "$@"; do interrompre FREEPDB1 reprendre APRES "$e" || return 1; done
}

tout() {
  vider_acces
  s=$(printf 'SET HEADING OFF FEEDBACK OFF\nSELECT COUNT(*) FROM V$PDBS;\nEXIT\n' | sqlplus -s / as sysdba | tr -d '[:space:]')
  [ "$s" = 2 ] && [ "$(requete FREEPDB1 "SELECT COUNT(*) FROM DBA_OBJECTS WHERE owner='COOP';")" = 0 ] \
    || { echo "REFUS : cette base n'est pas neuve. Utiliser un nouveau projet Compose d'essai."; exit 1; }
  titre "Preparation"; cloner C8_C1 C8_F1

  titre "D1. Interruption reelle pendant le chargement des CSV (etape 3)"
  interrompre FREEPDB1 installer CSV 3 || exit 1; etat FREEPDB1
  rejouer 4 || exit 1
  constat $(grep -q "Reprise a l'etape 2" /tmp/c8r/FREEPDB1.sortie; echo $?) "reprise a l'etape 2, puis nouvel arret a la fin de la 4"
  interrompre FREEPDB1 reprendre AVANT 5 || exit 1
  cloner C8_F5
  titre "D2. Etapes 7 et 8 rejouees apres tous leurs effets"
  rejouer 7 8; interrompre FREEPDB1 reprendre AVANT 9 || exit 1; etat FREEPDB1
  cloner C8_A C8_A2 C8_B1 C8_B2 C8_C2 C8_C3
  # Bases independantes : A, B, C et F en meme temps.
  for c in a a2 b c f; do ( nb=0 ko=0; cas_$c; echo "BILAN $nb $ko" ) > "/tmp/c8r/cas_$c.txt" 2>&1 & done; wait
  for c in a a2 b c f; do grep -v '^BILAN' "/tmp/c8r/cas_$c.txt"
    read -r _ n k < <(grep '^BILAN' "/tmp/c8r/cas_$c.txt" || echo "BILAN 0 1"); nb=$((nb+n)) ko=$((ko+k)); done

  titre "D2 suite. Etapes 10, 11 et 12 rejouees apres tous leurs effets"
  rejouer 10 11 12
  titre "D3. Mot de passe refuse avant la creation du compte (etape 18), puis corrige"
  essayer 1 FREEPDB1 reprendre 'MDP_AUDITEUR_COOP=refuse"par-l-outil'; contient "Aucun compte cree"; contient "puis : bash installer.sh reprendre"
  constat $([ "$(requete FREEPDB1 "SELECT COUNT(*) FROM DBA_USERS WHERE username='AUDITEUR_COOP';")" = 0 ]; echo $?) "AUDITEUR_COOP absent"
  titre "D4. Etapes 19 et 20 rejouees apres tous leurs effets"
  rejouer 19 20
  titre "D5. Etapes L5 et L6 rejouables (21, 24, 25, 26), apres tous leurs effets"
  rejouer 21 24 25 26
  essayer 0 FREEPDB1 reprendre; contient "INSTALLATION TERMINEE"; contient "perimetre complet"

  titre "E. Installation terminee : deux refus sans effet"
  avant="$(etat FREEPDB1) $(bash executer_c8.sh empreinte)"
  essayer 3 FREEPDB1 installer; essayer 3 FREEPDB1 reprendre
  apres="$(etat FREEPDB1) $(bash executer_c8.sh empreinte)"; echo "$apres"
  identique "$avant" "$apres" "donnees, objets, roles, comptes et mots de passe identiques"

  titre "BILAN"
  constat $([ "$(requete FREEPDB1 "SELECT COUNT(*) FROM DBA_TRIGGERS WHERE trigger_name='C8_PAUSE';")" = 0 ]; echo $?) "aucune pause de test restante"
  local secrets=0 v; for v in APP_USER_PASSWORD ${!MDP_@}; do grep -rqF --exclude=acces -- "${!v}" /tmp/c8r && secrets=1; done
  constat $secrets "aucun mot de passe du projet dans les sorties"
  if [ $ko = 0 ]; then echo "C8 reprise : les $nb controles sont passes."; else echo "C8 reprise : ECHEC, $ko ecart(s) sur $nb controles"; exit 1; fi
}
synthese() {   # bases C8_A et C8_B1 laissees par "tout"
  local b; for b in C8_A C8_B1; do
    echo "=== $b : objets laisses par l'interruption"; avant=$(etat $b); echo "$avant"
    essayer 4 $b reprendre
    apres=$(etat $b); echo "=== $b : apres"; echo "$apres"; identique "$avant" "$apres" "rien n'a change"; echo
  done
  [ $ko = 0 ] && echo "Synthese : les $nb controles sont passes."
}
case "${1:-}" in tout) tout ;; synthese) synthese ;; *) sed -n '2,15p' "$0"; exit 2 ;; esac
