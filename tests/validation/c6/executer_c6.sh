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
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c6 /tmp/captures
ACCES=/tmp/c6/acces
. ../../outils/comptes.sh
SECURITE=/projet/sql/08_security
COMPTES="C6_ANALYSTE:ROLE_C6_ANALYSTE C6_AGENT_ANGERS:ROLE_C6_AGENT_SITE C6_AGENT_LAVAL:ROLE_C6_AGENT_SITE
         C6_OPERATEUR:ROLE_C6_OPERATEUR C6_AUDITEUR:ROLE_C6_AUDITEUR"

sql() {   # sql <compte> @script [parametres]
  local compte=$1; shift
  sqlplus -L -s "$compte/$(mdp "$compte")@//localhost/$SERVICE_BASE" "$@" </dev/null
}
sysdba() {   # entree standard : des commandes SQL*Plus
  { [ "$SERVICE_BASE" = XE ] || printf 'SET FEEDBACK OFF\nALTER SESSION SET CONTAINER = %s;\n' "$SERVICE_BASE"
    cat; } | sqlplus -s / as sysdba
}
etape() { "$@" > /tmp/c6/etape.log 2>&1 || { tail -25 /tmp/c6/etape.log; echo "ECHEC : installation"; return 1; }; }

creer_compte() {   # creer_compte <compte> <role> <secret> [confirmation]
  printf '%s\n%s\n' "$3" "${4-$3}" | bash $SECURITE/05_c6_creer_compte.sh "$1" "$2" 2>&1
}

installer() {
  local schema=01_schema/01_schema_oracle.sql p c r
  sysdba < c6_environnement.sql || return 1
  vider_acces
  proprietaire COOP_C6 || return 1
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
    creer_compte "${c%:*}" "${c#*:}" "$p" > /tmp/c6/etape.log || { cat /tmp/c6/etape.log; return 1; }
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
JETONS=""; J=""; mdp_ok=0; mdp_ko=0
jeton() { J="K$(head -c 30 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | cut -c1-8)"; JETONS="$JETONS $J"; }
constat() {   # constat <code retour> <libelle>
  if [ "$1" = 0 ]; then mdp_ok=$((mdp_ok+1)); echo "OK    $2"; else mdp_ko=$((mdp_ko+1)); echo "ECART $2"; fi
}
etat() {   # etat <compte> : numero, etat et nombre de droits, ou "absent"
  printf "SET HEADING OFF FEEDBACK OFF\nSELECT 'etat=' || user_id || ' ' || account_status || ' droits '
    || ((SELECT COUNT(*) FROM DBA_ROLE_PRIVS WHERE grantee = u.username)
      + (SELECT COUNT(*) FROM DBA_SYS_PRIVS WHERE grantee = u.username)) FROM DBA_USERS u WHERE username = '%s';\n" "$1" \
    | sysdba | sed -n 's/^etat=//p' | grep . || echo absent
}
connecter() {   # connecter <compte> <secret> : vraie connexion, secret saisi a l'invite
  printf '"%s"\n' "$2" | sqlplus -L -s "$(cible "$1")" @c6_mdp_connexion.sql 2>&1
}
sans_secret() { ! grep -qF "$J" <<< "$1"; }
inscrire() { echo "@c6_inscrire.sql $1" | sysdba; }
accepte() {   # accepte <compte> <libelle> <secret>
  local t code
  t=$(creer_compte "$1" ROLE_C6_ANALYSTE "$3"); code=$?
  [ $code = 0 ] && grep -q "^Cree : $1, role ROLE_C6_ANALYSTE, mot de passe verifie" <<< "$t" && sans_secret "$t"
  constat $? "$2 : compte $1 cree, secret absent de la sortie"
  inscrire "$1"
  t=$(connecter "$1" "$3")
  grep -q "^Compte $1," <<< "$t" && grep -q 'Roles actifs : ROLE_C6_ANALYSTE ; privileges systeme : CREATE SESSION$' <<< "$t" \
    && grep -q 'V_PANIER_DISPO : 3 paniers' <<< "$t"
  constat $? "$2 : connexion reussie, role ROLE_C6_ANALYSTE seul, vue lisible"
  t=$(connecter "$1" "${3}x"); grep -q 'ORA-01017' <<< "$t"; constat $? "$2 : autre mot de passe refuse (ORA-01017)"
}
refuse() {   # refuse <compte> <libelle> <message attendu> <code retour> <sortie du script>
  [ "$4" != 0 ] && grep -qF "$3" <<< "$5" && ! grep -q '^Cree' <<< "$5" && sans_secret "$5"
  constat $? "$2 : refus, secret absent de la sortie"
  grep -E '^(ORA-|SP2-|REFUS|INTERRUPTION)' <<< "$5" | grep -v ORA-06512 | sed "s/$J/***/g; s/^/        /"
  [ "$(etat "$1")" = absent ]; constat $? "$2 : aucun compte $1"
}
mots_de_passe() {
  local t code n p pa ja avant long pid i recent=1; [ "$SERVICE_BASE" = XE ] && recent=0
  JETONS=""; mdp_ok=0; mdp_ko=0
  echo 'SELECT banner FROM V$VERSION WHERE ROWNUM = 1;' | sysdba | grep Oracle
  jeton; pa="Aa1'||USER||'$J"
  accepte C6_MDP_APOSTROPHE "apostrophe" "$pa"
  jeton; accepte C6_MDP_SPECIAUX "speciaux &;@/\\\$%#!?*()<>|~^" "B&z;@/\\\$%#!?*()<>|~^$J"
  jeton; accepte C6_MDP_ESPACES  "espaces et -_.,:[]{}=+\`" "C c -_.,:[]{}=+\` $J"
  jeton; accepte C6_MDP_ACCENTS  "accents et symbole euro" "Dé à ç €$J"

  t=$(creer_compte C6_MDP_VIDE ROLE_C6_ANALYSTE ""); refuse C6_MDP_VIDE "mot de passe vide" "REFUS : mot de passe vide" $? "$t"
  jeton; t=$(creer_compte C6_MDP_DIFFERENT ROLE_C6_ANALYSTE "E1$J" "E2$J")
  refuse C6_MDP_DIFFERENT "confirmation differente" "REFUS : les deux saisies different" $? "$t"
  jeton; t=$(creer_compte C6_MDP_GUILLEMET ROLE_C6_ANALYSTE "F1\"$J")
  refuse C6_MDP_GUILLEMET "guillemet double" "REFUS : guillemet double non pris en charge" $? "$t"
  if [ $recent = 0 ]; then
    jeton; long="G1$(printf 'g%.0s' $(seq 1 20))$J"; t=$(creer_compte C6_MDP_LONG ROLE_C6_ANALYSTE "$long")   # 31 octets
    refuse C6_MDP_LONG "31 octets, refuse par Oracle" "ORA-00988" $? "$t"
  fi
  # Mot de passe enregistre, mais connexion impossible : ici, un service inexistant.
  jeton; t=$(CIBLE_VERIFICATION=service_inconnu creer_compte C6_MDP_INJOIGNABLE ROLE_C6_ANALYSTE "I1$J")
  refuse C6_MDP_INJOIGNABLE "connexion impossible" "REFUS : connexion impossible avec ce mot de passe" $? "$t"

  # Etape SQL seule, sans le lanceur : jamais annoncee comme utilisable.
  jeton; t=$(saisir "F2\"$J" admin @$SECURITE/05_c6_creer_compte.sql C6_MDP_ETAPE1 ROLE_C6_ANALYSTE); code=$?
  if [ $recent = 1 ]; then
    refuse C6_MDP_ETAPE1 "guillemet double, etape SQL seule" "ORA-25716" $code "$t"
  else
    inscrire C6_MDP_ETAPE1
    [ $code = 0 ] && grep -q 'VERROUILLE et sans role. Etape restante' <<< "$t" && ! grep -q '^Cree' <<< "$t" && sans_secret "$t"
    constat $? "guillemet double, etape SQL seule sur 11g : annonce VERROUILLE et etape restante"
    [[ "$(etat C6_MDP_ETAPE1)" == *" LOCKED droits 0" ]]; constat $? "guillemet double, etape SQL seule sur 11g : verrouille, aucun droit"
  fi

  # Interruptions.
  jeton; t=$(printf 'L1%s\n' "$J" | bash $SECURITE/05_c6_creer_compte.sh C6_MDP_COUPE ROLE_C6_ANALYSTE 2>&1)
  refuse C6_MDP_COUPE "saisie coupee avant la confirmation" "REFUS : saisie interrompue" $? "$t"
  t=$(admin @$SECURITE/05_c6_creer_compte.sql C6_MDP_COUPE ROLE_C6_ANALYSTE </dev/null 2>&1)
  refuse C6_MDP_COUPE "saisie coupee pendant PASSWORD" "ORA-20937" $? "$t"
  # Signal d'arret des que le compte existe : le lanceur doit retirer son compte.
  jeton; printf 'M1%s\nM1%s\n' "$J" "$J" | bash $SECURITE/05_c6_creer_compte.sh C6_MDP_ARRET ROLE_C6_ANALYSTE > /tmp/c6/arret.log 2>&1 &
  pid=$!; for i in $(seq 1 60); do [ "$(etat C6_MDP_ARRET)" = absent ] || break; done
  kill -TERM $pid; wait $pid; code=$?
  refuse C6_MDP_ARRET "signal d'arret pendant la creation" INTERRUPTION $code "$(cat /tmp/c6/arret.log)"
  # Arret brutal pendant PASSWORD : rien ne peut nettoyer, mais rien n'est utilisable.
  # exec : $pid est SQL*Plus lui-meme. Le tube reste ouvert jusqu'apres sa mort, sinon
  # il verrait une fin de saisie et retirerait son compte normalement.
  mkfifo /tmp/c6/tube 2>/dev/null; sleep 30 > /tmp/c6/tube & i=$!
  ( [ -n "$PDB_ADMIN" ] && export ORACLE_PDB_SID=$PDB_ADMIN
    exec sqlplus -s / as sysdba @$SECURITE/05_c6_creer_compte.sql C6_MDP_BRUTAL ROLE_C6_ANALYSTE ) < /tmp/c6/tube > /dev/null 2>&1 & pid=$!
  for n in $(seq 1 60); do [ "$(etat C6_MDP_BRUTAL)" = absent ] || break; done
  kill -KILL $pid 2>/dev/null; wait $pid 2>/dev/null; code=$?; kill $i 2>/dev/null; wait $i 2>/dev/null
  t=$(etat C6_MDP_BRUTAL); [ $code = 137 ] && [[ "$t" == *" LOCKED droits 0" ]]
  constat $? "arret brutal de SQL*Plus pendant PASSWORD (code $code) : compte ${t#* }, inutilisable"
  [ "$t" = absent ] || inscrire C6_MDP_BRUTAL

  # Erreurs avant toute creation, et comptes existants.
  avant=$(etat C6_MDP_APOSTROPHE)
  jeton; t=$(creer_compte C6_MDP_APOSTROPHE ROLE_C6_OPERATEUR "H1$J"); code=$?
  [ $code != 0 ] && grep -q 'ORA-20953' <<< "$t" && sans_secret "$t"; constat $? "nom deja pris : ORA-20953, secret absent de la sortie"
  t=$(connecter C6_MDP_APOSTROPHE "$pa"); [ "$avant" = "$(etat C6_MDP_APOSTROPHE)" ] && grep -q '^Compte' <<< "$t"
  constat $? "nom deja pris : compte existant et son mot de passe intacts"
  t=$(admin @$SECURITE/06_c6_finir_compte.sql C6_MDP_APOSTROPHE 999999999 RETIRER ROLE_C6_ANALYSTE </dev/null); code=$?
  [ $code != 0 ] && grep -q 'ORA-20939' <<< "$t" && [ "$avant" = "$(etat C6_MDP_APOSTROPHE)" ]
  constat $? "suppression demandee avec un autre numero interne : refusee, compte intact"
  jeton; t=$(creer_compte C6_MDP_SANSROLE ROLE_C6_INCONNU "H2$J")
  refuse C6_MDP_SANSROLE "role inexistant" "ORA-20954" $? "$t"

  # Outil de changement du mot de passe du projet, essaye sur un compte jetable.
  jeton; p=$J; jeton; p="$p$J"
  t=$(printf '%s\n%s\n' "$p" "$p" | APP_USER=C6_ANALYSTE APP_USER_PASSWORD=$(mdp C6_ANALYSTE) bash /outils/changer_mdp_projet.sh 2>&1); code=$?
  [ $code = 0 ] && grep -q 'reussie avec le nouveau' <<< "$t" && grep -q 'ancien mot de passe refuse (ORA-01017)' <<< "$t" && ! grep -qF "$p" <<< "$t"
  constat $? "outil de rotation : nouveau mot de passe accepte, ancien refuse, secret absent de la sortie"
  t=$(printf '%s\n%s\n' "a'b c" "a'b c" | APP_USER=C6_ANALYSTE bash /outils/changer_mdp_projet.sh 2>&1); code=$?
  [ $code != 0 ] && grep -q "format non accepte, rien n'est change" <<< "$t" && ! grep -q 'ORA-' <<< "$(authentifier C6_ANALYSTE "$p")"
  constat $? "outil de rotation : format refuse, mot de passe inchange"

  # Rien de conserve : textes SQL et audit d'Oracle, fichiers du test.
  t=$(secrets_absents $JETONS $(cut -d' ' -f2 "$ACCES") "$APP_USER_PASSWORD"); constat $? "${t#OK    }"
  n=0; for p in $JETONS; do grep -rqF --exclude=tube "$p" /tmp/c6 /tmp/captures && n=$((n+1)); done
  [ $n = 0 ]; constat $? "secrets de test retrouves dans les fichiers : $n sur $(wc -w <<< "$JETONS")"

  if [ $mdp_ko = 0 ]; then echo "C6 mots de passe : les $mdp_ok controles sont passes."
  else echo "ECHEC C6 mots de passe : $mdp_ko ecart(s) sur $((mdp_ok+mdp_ko)) controles"; return 1; fi
}

matrice() { echo "@$SECURITE/04_c6_verifier.sql COOP_C6 ROLE_C6" | sysdba; }

capture() {
  [ -f "../captures/$2.sql" ] && [ -n "$(mdp "$1")" ] || { echo "Compte ou demonstration inconnus : $1 $2"; return 2; }
  sqlplus -L "$1/$(mdp "$1")@//localhost/$SERVICE_BASE" @../captures/session.sql "$2" </dev/null
}

supprimer() { sysdba < c6_supprimer.sql && vider_acces; }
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
