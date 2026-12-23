#!/bin/bash
# Tests C6 : roles, vues et droits, avec de vrais comptes Oracle jetables.
#
#   bash executer_c6.sh tout               installe, teste, retire tout
# ou, etape par etape :
#   bash executer_c6.sh installer          COOP_C6, roles ROLE_C6_*, vues, comptes
#   bash executer_c6.sh tester
#   bash executer_c6.sh capture <compte> <nom>   demonstration, commandes affichees
#   bash executer_c6.sh mots_de_passe      creation de comptes, caracteres speciaux, refus
#   bash executer_c6.sh supprimer          comptes et roles inscrits au registre
#
# Les mots de passe sont tires au hasard a chaque installation et restent dans
# le conteneur, dans un fichier lisible par le seul compte oracle.
set -uo pipefail
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c6 /tmp/captures
SECURITE=/projet/sql/08_security
PDB=""; [ "$SERVICE_BASE" = XE ] || PDB="ORACLE_PDB_SID=$SERVICE_BASE"
COMPTES="C6_ANALYSTE:ROLE_C6_ANALYSTE C6_AGENT_ANGERS:ROLE_C6_AGENT_SITE C6_AGENT_LAVAL:ROLE_C6_AGENT_SITE
         C6_OPERATEUR:ROLE_C6_OPERATEUR C6_AUDITEUR:ROLE_C6_AUDITEUR"

mdp() { sed -n "s/^$1 //p" /tmp/c6/acces; }
nouveau_mdp() { printf 'a%s' "$(head -c 60 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | cut -c1-24)"; }
sql() {   # sql <compte> @script [parametres]
  local compte=$1; shift
  sqlplus -L -s "$compte/$(mdp "$compte")@//localhost/$SERVICE_BASE" "$@" </dev/null
}
sysdba() {   # entree standard : des commandes SQL*Plus
  { [ "$SERVICE_BASE" = XE ] || printf 'SET FEEDBACK OFF\nALTER SESSION SET CONTAINER = %s;\n' "$SERVICE_BASE"
    cat; } | sqlplus -s / as sysdba
}
etape() { "$@" > /tmp/c6/etape.log 2>&1 || { tail -25 /tmp/c6/etape.log; echo "ECHEC : installation"; return 1; }; }

# saisir <secret> <confirmation> commande... : repond aux deux invites de PASSWORD
# quand elles apparaissent, comme au clavier. Le secret ne passe que par l'entree
# standard : ni ligne de commande, ni fichier, ni variable SQL*Plus.
saisir() {
  local reponses=("$1" "$2") n=0 vu="" ch entree sortie pid; shift 2
  coproc SAISIE { "$@" 2>&1; }
  pid=$SAISIE_PID
  exec {entree}<&"${SAISIE[0]}" {sortie}>&"${SAISIE[1]}"
  eval "exec ${SAISIE[0]}<&- ${SAISIE[1]}>&-"
  while IFS= read -r -t 30 -n 1 -d '' ch <&"$entree"; do
    printf '%s' "$ch"; vu+=$ch
    if [[ "$vu" == *"assword: " ]] && [ $n -lt 2 ]; then
      printf '%s\n' "${reponses[$n]}" >&"$sortie"; n=$((n+1)); vu=""
    fi
  done
  exec {entree}<&- {sortie}>&-
  wait "$pid"
}
creer_compte() {   # creer_compte <compte> <role> <secret> <confirmation>
  saisir "$3" "$4" env $PDB sqlplus -s / as sysdba @$SECURITE/05_c6_creer_compte.sql "$1" "$2"
}

installer() {
  local schema=01_schema/01_schema_oracle.sql p c r
  : > /tmp/c6/acces
  p=$(nouveau_mdp)
  sysdba < c6_environnement.sql || return 1
  saisir "$p" "$p" env $PDB sqlplus -s / as sysdba @c6_mdp_proprietaire.sql > /tmp/c6/etape.log || { cat /tmp/c6/etape.log; return 1; }
  echo "COOP_C6 $p" >> /tmp/c6/acces
  [ "$SERVICE_BASE" = XE ] && schema=02_loading/00_compat_11g.sql
  # Memes scripts que le schema du projet : schema de Ruben, C1-C2, C3, puis C6.
  ( cd "/projet/sql/$(dirname $schema)" && etape sql COOP_C6 "@$(basename $schema)" ) || return 1
  ( cd /projet/sql/06_transactions \
      && etape sql COOP_C6 @00_installer_c1_c2.sql && grep '^OK' /tmp/c6/etape.log \
      && etape sql COOP_C6 @08_installer_c3.sql && grep '^OK : TRG' /tmp/c6/etape.log ) || return 1

  echo "@$SECURITE/01_c6_roles.sql ROLE_C6" | sysdba || return 1
  for r in ANALYSTE AGENT_SITE OPERATEUR AUDITEUR; do
    echo "@c6_inscrire.sql ROLE_C6_$r" | sysdba || return 1
  done
  sql COOP_C6 @$SECURITE/02_c6_vues.sql || return 1
  sql COOP_C6 @$SECURITE/03_c6_privileges.sql ROLE_C6 || return 1
  for c in $COMPTES; do
    p=$(nouveau_mdp)
    creer_compte "${c%:*}" "${c#*:}" "$p" "$p" > /tmp/c6/etape.log || { cat /tmp/c6/etape.log; return 1; }
    grep '^Cree' /tmp/c6/etape.log
    echo "@c6_inscrire.sql ${c%:*}" | sysdba || return 1
    echo "${c%:*} $p" >> /tmp/c6/acces
  done
  sql COOP_C6 @c6_donnees.sql
}

ko=0
essai() {   # essai <identique|change> <compte> @script [parametres]
  local effet=$1 avant apres; shift
  echo; echo "################ $*"
  avant=$(sql COOP_C6 @c6_empreinte.sql)
  sql "$@" || { echo "ECHEC : $*"; ko=1; }
  apres=$(sql COOP_C6 @c6_empreinte.sql)
  if [[ "$avant" != COMMANDE=* || "$apres" != COMMANDE=* ]]; then echo "ECART empreinte illisible"; ko=1
  elif [ "$effet" = identique ] && [ "$avant" != "$apres" ]; then
    echo "ECART contenu modifie : $avant -> $apres"; ko=1
  elif [ "$effet" = identique ]; then echo "OK    aucun effet sur COOP_C6 (tables, droits, objets)"
  else echo "Avant : $avant"; echo "Apres : $apres"; fi
}

tester() {
  ko=0
  essai identique COOP_C6         @c6_temoin.sql
  essai identique C6_OPERATEUR    @c6_test_operateur_refus.sql
  essai change    C6_OPERATEUR    @c6_test_operateur_package.sql
  essai identique C6_ANALYSTE     @c6_test_analyste.sql
  essai identique C6_AGENT_ANGERS @c6_test_agent.sql Angers C6_AGENT_LAVAL 9000000000003
  essai identique C6_AGENT_LAVAL  @c6_test_agent.sql Laval C6_AGENT_ANGERS 9000000000002
  essai identique C6_AUDITEUR     @c6_test_auditeur.sql
  echo; echo "################ matrice des droits"
  matrice || { echo "ECHEC : matrice"; ko=1; }
  echo; echo "################ creation de comptes et mots de passe"
  mots_de_passe || ko=1
  echo; echo "################ nettoyage du jeu d'essai"
  sql COOP_C6 @c6_nettoyer.sql || ko=1
  return $ko
}

# --- Creation de comptes : chaque secret contient un jeton aleatoire unique, que
# l'on recherche ensuite partout. Aucun secret n'est affiche.
JETONS=""; mdp_ok=0; mdp_ko=0
jeton() { J="K$(head -c 30 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | cut -c1-8)"; JETONS="$JETONS $J"; }
constat() {   # constat <code retour> <libelle>
  if [ "$1" = 0 ]; then mdp_ok=$((mdp_ok+1)); echo "OK    $2"; else mdp_ko=$((mdp_ko+1)); echo "ECART $2"; fi
}
existe() { printf "SET HEADING OFF FEEDBACK OFF\nSELECT 'nb=' || COUNT(*) FROM DBA_USERS WHERE username = '%s';\n" "$1" | sysdba | grep -q 'nb=1'; }
se_connecter() {   # se_connecter <compte> <secret> : secret saisi a l'invite, entre guillemets
  local cible="$1@//localhost/$SERVICE_BASE"; [ "$SERVICE_BASE" = XE ] && cible=$1
  printf '"%s"\n' "$2" | sqlplus -L -s "$cible" @c6_mdp_connexion.sql 2>&1
}
accepte() {   # accepte <compte> <libelle> <secret>
  local t code
  t=$(creer_compte "$1" ROLE_C6_ANALYSTE "$3" "$3"); code=$?
  [ $code = 0 ] && grep -q "^Cree : $1, role ROLE_C6_ANALYSTE" <<< "$t"; constat $? "$2 : compte $1 cree"
  echo "@c6_inscrire.sql $1" | sysdba
  ! grep -qF "$J" <<< "$t"; constat $? "$2 : secret absent de la sortie"
  t=$(se_connecter "$1" "$3")
  grep -q "^Compte $1," <<< "$t" && grep -q 'Roles actifs : ROLE_C6_ANALYSTE ; privileges systeme : CREATE SESSION$' <<< "$t" \
    && grep -q 'V_PANIER_DISPO : 3 paniers' <<< "$t"
  constat $? "$2 : connexion reussie, role ROLE_C6_ANALYSTE seul, vue lisible"
  t=$(se_connecter "$1" "${3}x"); grep -q 'ORA-01017' <<< "$t"; constat $? "$2 : autre mot de passe refuse (ORA-01017)"
}
refuse() {   # refuse <compte> <libelle> <secret> <confirmation> <message Oracle attendu>
  local t code
  t=$(creer_compte "$1" ROLE_C6_ANALYSTE "$3" "$4"); code=$?
  [ $code != 0 ] && grep -qF "$5" <<< "$t" && grep -q "ORA-20937: Mot de passe refuse.*" <<< "$t"
  constat $? "$2 : refus par $5"
  if [ -n "$3" ]; then ! grep -qF "$J" <<< "$t"; constat $? "$2 : secret absent de la sortie"; fi
  grep -E '^(ORA-|SP2-)' <<< "$t" | grep -v ORA-06512 | sed "s/$J/***/g; s/^/        /"
  ! existe "$1"; constat $? "$2 : aucun compte $1"
}
mots_de_passe() {
  local t code n p long recent=1; [ "$SERVICE_BASE" = XE ] && recent=0
  JETONS=""; mdp_ok=0; mdp_ko=0
  echo 'SELECT banner FROM V$VERSION WHERE ROWNUM = 1;' | sysdba | grep Oracle
  jeton; local ja=$J pa="Aa1'||USER||'$J"
  accepte C6_MDP_APOSTROPHE "apostrophe" "$pa"
  jeton; accepte C6_MDP_SPECIAUX "speciaux &;@/\\\$%#!?*()<>|~^" "B&z;@/\\\$%#!?*()<>|~^$J"
  jeton; accepte C6_MDP_ESPACES  "espaces et -_.,:[]{}=+\`" "C c -_.,:[]{}=+\` $J"
  jeton; accepte C6_MDP_ACCENTS  "accents et symbole euro" "Dé à ç €$J"

  refuse C6_MDP_VIDE "mot de passe vide" "" "" ORA-00988
  jeton; refuse C6_MDP_DIFFERENT "confirmation differente" "E1$J" "E2$J" SP2-0650
  if [ $recent = 1 ]; then
    jeton; refuse C6_MDP_GUILLEMET "guillemet double" "F1\"$J" "F1\"$J" ORA-25716
  else
    jeton; long="G1$(printf 'g%.0s' $(seq 1 20))$J"      # 31 octets
    refuse C6_MDP_LONG "31 octets" "$long" "$long" ORA-00988
    # 11g enregistre le guillemet, mais SQL*Plus ne permet pas de se connecter avec.
    jeton; t=$(creer_compte C6_MDP_GUILLEMET ROLE_C6_ANALYSTE "F1\"$J" "F1\"$J"); code=$?
    ! grep -qF "$J" <<< "$t"; constat $? "guillemet double : secret absent de la sortie"
    if [ $code = 0 ]; then
      echo "@c6_inscrire.sql C6_MDP_GUILLEMET" | sysdba
      t=$(se_connecter C6_MDP_GUILLEMET "F1\"$J"); grep -q '^Compte' <<< "$t" \
        || echo "LIMITE guillemet double : accepte par 11g, mais connexion impossible avec SQL*Plus (documente)"
    fi
  fi

  # Erreurs de creation. Le secret est propose, mais jamais demande.
  jeton; t=$(creer_compte C6_MDP_APOSTROPHE ROLE_C6_ANALYSTE "H1$J" "H1$J"); code=$?
  [ $code != 0 ] && grep -q 'ORA-20953' <<< "$t" && ! grep -qi 'assword' <<< "$t" && ! grep -qF "$J" <<< "$t"
  constat $? "nom deja pris : ORA-20953, aucun secret demande ni affiche"
  t=$(se_connecter C6_MDP_APOSTROPHE "$pa"); grep -q '^Compte' <<< "$t"; constat $? "nom deja pris : compte existant intact"
  jeton; t=$(creer_compte C6_MDP_SANSROLE ROLE_C6_INCONNU "H2$J" "H2$J"); code=$?
  [ $code != 0 ] && grep -q 'ORA-20954' <<< "$t" && ! grep -qi 'assword' <<< "$t" && ! grep -qF "$J" <<< "$t"
  constat $? "role inexistant : ORA-20954, aucun secret demande ni affiche"
  ! existe C6_MDP_SANSROLE; constat $? "role inexistant : aucun compte C6_MDP_SANSROLE"

  # Administrateur jetable qui peut creer un compte mais pas donner le role.
  p=$(nouveau_mdp); creer_compte C6_MDP_ADMIN ROLE_C6_ANALYSTE "$p" "$p" > /dev/null; echo "@c6_inscrire.sql C6_MDP_ADMIN" | sysdba
  echo "GRANT CREATE USER, DROP USER, ALTER USER, SELECT ANY DICTIONARY TO C6_MDP_ADMIN;" | sysdba | grep -vE '^$|Grant succeeded'
  jeton; t=$(saisir "H3$J" "H3$J" sqlplus -L -s "C6_MDP_ADMIN/$p@//localhost/$SERVICE_BASE" \
        @$SECURITE/05_c6_creer_compte.sql C6_MDP_SANSDROIT ROLE_C6_OPERATEUR); code=$?
  [ $code != 0 ] && grep -qE 'ORA-(01919|01924|01932)' <<< "$t" && ! grep -qi 'assword' <<< "$t" && ! grep -qF "$J" <<< "$t"
  constat $? "GRANT refuse apres CREATE USER : $(grep -oE 'ORA-0[0-9]+' <<< "$t" | head -1), aucun secret demande ni affiche"
  ! existe C6_MDP_SANSDROIT; constat $? "GRANT refuse : compte C6_MDP_SANSDROIT retire"

  # Rien de conserve : memoire SQL et audit d'Oracle, fichiers du test. Le temoin
  # prouve que la recherche trouve bien un texte present.
  printf "SELECT 'temoin_%s' FROM DUAL;\n" "$ja$ja" | sysdba > /dev/null
  t=$(sysdba < c6_mdp_memoire.sql)
  grep -qF "temoin_$ja$ja" <<< "$t"; constat $? "recherche en memoire : texte temoin retrouve"
  t=${t//"temoin_$ja$ja"/}; n=0
  for J in $JETONS; do grep -qF "$J" <<< "$t" && n=$((n+1)); grep -rqF "$J" /tmp/c6 /tmp/captures && n=$((n+1)); done
  [ $n = 0 ]; constat $? "secrets retrouves dans V\$SQL, l'audit ou les fichiers du test : $n sur $(wc -w <<< "$JETONS")"

  if [ $mdp_ko = 0 ]; then echo "C6 mots de passe : les $mdp_ok controles sont passes."
  else echo "ECHEC C6 mots de passe : $mdp_ko ecart(s) sur $((mdp_ok+mdp_ko)) controles"; return 1; fi
}

matrice() { echo "@$SECURITE/04_c6_verifier.sql COOP_C6 ROLE_C6" | sysdba; }

capture() {
  [ -f "../captures/$2.sql" ] && [ -n "$(mdp "$1")" ] || { echo "Compte ou demonstration inconnus : $1 $2"; return 2; }
  sqlplus -L "$1/$(mdp "$1")@//localhost/$SERVICE_BASE" @../captures/session.sql "$2" </dev/null
}

supprimer() { sysdba < c6_supprimer.sql && : > /tmp/c6/acces; }
empreinte() { bash ../../concurrency/executer_c4.sh empreinte; }

tout() {
  local etat_avant etat_apres total=0
  etat_avant=$(empreinte)
  { installer && tester; } || total=1
  echo; echo "################ FIN"
  supprimer || total=1
  etat_apres=$(empreinte)
  echo "Schema $APP_USER avant : $etat_avant"
  echo "Schema $APP_USER apres : $etat_apres"
  if [[ "$etat_avant" == CLIENT_SOURCE=* && "$etat_avant" = "$etat_apres" ]]; then echo "OK : donnees du projet inchangees."
  else echo "ECART : donnees du projet modifiees ou empreinte illisible"; total=1; fi
  if [ $total = 0 ]; then echo "C6 : tous les tests sont passes."; else echo "C6 : ECHEC"; fi
  return $total
}

case "${1:-} ${2:-}" in
  "tout "|"installer "|"tester "|"matrice "|"mots_de_passe "|"supprimer ") "$1" ;;
  "capture "?*) capture "$2" "${3:?demonstration manquante}" ;;
  *) sed -n '2,14p' "$0"; exit 2 ;;
esac
