#!/bin/bash
# Tests C7 : securite par ligne et masquage (VPD), avec de vrais comptes jetables.
#
#   bash executer_c7.sh tout               installe, teste, retire tout
# ou, etape par etape :
#   bash executer_c7.sh installer          COOP_C7, C6, comptes ; politiques inactives
#   bash executer_c7.sh abus GRANT|REVOKE  droits abusifs de la demonstration
#   bash executer_c7.sh activer | verifier | desactiver
#   bash executer_c7.sh capture <compte> <nom>
#   bash executer_c7.sh supprimer
#
# Oracle 11g XE n'a pas cette option : "tout" y constate l'indisponibilite.
set -uo pipefail
cd "$(dirname "$0")"
umask 077
mkdir -p /tmp/c7 /tmp/captures
ACCES=/tmp/c7/acces
. ../../outils/comptes.sh
SECURITE=/projet/sql/08_security
COMPTES="C7_ANALYSTE:ROLE_C7_ANALYSTE C7_AGENT_ANGERS:ROLE_C7_AGENT_SITE C7_AGENT_LAVAL:ROLE_C7_AGENT_SITE
         C7_OPERATEUR:ROLE_C7_OPERATEUR C7_AUDITEUR:ROLE_C7_AUDITEUR"

sql() {   # sql <compte> @script [parametres]
  local compte=$1; shift
  sqlplus -L -s "$compte/$(mdp "$compte")@//localhost/$SERVICE_BASE" "$@" </dev/null
}
etape() { "$@" > /tmp/c7/etape.log 2>&1 || { tail -25 /tmp/c7/etape.log; echo "ECHEC : installation"; return 1; }; }
inscrire() { admin @$OUTILS/inscrire_compte.sql C7 "$1" </dev/null; }

installer() {
  local c r p
  admin @$OUTILS/proprietaire_jetable.sql C7 </dev/null || return 1
  vider_acces
  proprietaire COOP_C7 || return 1
  # Memes scripts que le schema du projet : Ruben, C1-C2, C3, C6, puis C7.
  ( cd /projet/sql/01_schema && etape sql COOP_C7 @01_schema_oracle.sql ) || return 1
  ( cd /projet/sql/06_transactions \
      && etape sql COOP_C7 @00_installer_c1_c2.sql && grep '^OK' /tmp/c7/etape.log \
      && etape sql COOP_C7 @08_installer_c3.sql && grep '^OK : TRG' /tmp/c7/etape.log ) || return 1
  admin @$SECURITE/01_c6_roles.sql ROLE_C7 </dev/null || return 1
  for r in ANALYSTE AGENT_SITE OPERATEUR AUDITEUR; do inscrire ROLE_C7_$r || return 1; done
  sql COOP_C7 @$SECURITE/02_c6_vues.sql || return 1
  sql COOP_C7 @$SECURITE/03_c6_privileges.sql ROLE_C7 > /dev/null || return 1
  sql COOP_C7 @$SECURITE/10_c7_politiques.sql || return 1
  for c in $COMPTES; do
    p=$(nouveau_mdp)
    printf '%s\n%s\n' "$p" "$p" | bash $SECURITE/05_c6_creer_compte.sh "${c%:*}" "${c#*:}" 2>/dev/null || return 1
    inscrire "${c%:*}" || return 1
    printf '%s %s\n' "${c%:*}" "$p" >> "$ACCES"
  done
  sql COOP_C7 @c7_donnees.sql
}
activer()    { admin @$SECURITE/11_c7_activer.sql COOP_C7 </dev/null; }
verifier()   { admin @$SECURITE/12_c7_verifier.sql COOP_C7 </dev/null; }
desactiver() { admin @$SECURITE/13_c7_desactiver.sql COOP_C7 </dev/null; }
abus()       { sql COOP_C7 @c7_droits_abusifs.sql "$1"; }
matrice()    { admin @$SECURITE/04_c6_verifier.sql COOP_C7 ROLE_C7 </dev/null; }

ko=0; nb=0
constat() { nb=$((nb+1)); if [ "$1" = 0 ]; then echo "OK    $2"; else ko=1; echo "ECART $2"; fi; }
essai() {   # essai <compte> @script [parametres] : aucun effet admis sur les tables
  local avant apres
  echo; echo "################ $*"
  avant=$(sql COOP_C7 @c7_empreinte.sql)
  sql "$@" || { echo "ECHEC : $*"; ko=1; }
  apres=$(sql COOP_C7 @c7_empreinte.sql)
  [[ "$avant" == COMMANDE=* && "$avant" = "$apres" ]]; constat $? "E aucun effet sur les tables de COOP_C7"
}
vues() { local c; for c in $COMPTES; do echo "-- ${c%:*}"; sql "${c%:*}" @c7_vues.sql || return 1; done; }

tester() {
  local avant apres t
  ko=0; nb=0
  echo; echo "################ C6 seul : usage normal, puis droits abusifs"
  t=$(matrice); constat $? "A matrice C6 avant C7 : $(tail -1 <<< "$t")"
  avant=$(vues); constat $? "B contenu des vues C6 releve pour les cinq comptes"
  abus GRANT
  essai C7_AGENT_ANGERS @c7_1_avant.sql

  echo; echo "################ activation"
  activer || ko=1
  verifier || ko=1
  t=$(activer); [ $? != 0 ] && grep -q 'ORA-20912' <<< "$t"; constat $? "A deuxieme activation refusee (ORA-20912), rien n'est remplace"
  essai C7_AGENT_ANGERS @c7_2_agent.sql
  essai C7_AGENT_LAVAL  @c7_3_autre_profil.sql "Laval 2"
  essai C7_ANALYSTE     @c7_3_autre_profil.sql "Angers 1, Laval 2, Le Mans 1"
  essai C7_AUDITEUR     @c7_3_autre_profil.sql "-"
  essai COOP_C7         @c7_5_proprietaire.sql
  printf "SET HEADING OFF FEEDBACK OFF\nSELECT 'vu par ' || USER || ' : ' || (SELECT COUNT(*) FROM COOP_C7.COMMANDE) || ' commandes, '
    || (SELECT COUNT(email_source) FROM COOP_C7.CLIENT_SOURCE) || ' courriels' FROM DUAL;\nEXIT\n" > /tmp/c7/x.sql
  t=$(admin @/tmp/c7/x.sql </dev/null | grep 'vu par'); [ "$t" = "vu par SYS : 4 commandes, 2 courriels" ]
  constat $? "F limite, administrateur non filtre : $t"

  echo; echo "################ C6 avec C7, droits abusifs retires"
  abus REVOKE
  t=$(matrice); constat $? "A matrice C6 avec C7 : $(tail -1 <<< "$t")"
  apres=$(vues); echo "$apres"
  [[ -n "$avant" && "$avant" = "$apres" ]]; constat $? "B vues C6 : contenu identique avant et apres C7 pour les cinq comptes"
  essai C7_OPERATEUR @c7_4_operateur.sql normal
  echo "DELETE FROM COMPTE_SITE WHERE compte = 'C7_OPERATEUR';" > /tmp/c7/x.sql; echo "EXIT" >> /tmp/c7/x.sql; sql COOP_C7 @/tmp/c7/x.sql > /dev/null
  essai C7_OPERATEUR @c7_4_operateur.sql sans_site
  echo "INSERT INTO COMPTE_SITE (compte, id_site) SELECT 'C7_OPERATEUR', id_site FROM SITE;" > /tmp/c7/x.sql; echo "EXIT" >> /tmp/c7/x.sql; sql COOP_C7 @/tmp/c7/x.sql > /dev/null

  echo; echo "################ panne de la fonction de securite"
  abus GRANT; echo "DROP PACKAGE PKG_C7_SECURITE;" > /tmp/c7/x.sql; echo "EXIT" >> /tmp/c7/x.sql; sql COOP_C7 @/tmp/c7/x.sql > /dev/null
  sql C7_AGENT_ANGERS @c7_6_panne.sql || ko=1
  t=$(verifier); [ $? != 0 ] && grep -q 'ECART PKG_C7_SECURITE' <<< "$t"; constat $? "A la verification signale la fonction absente"
  sql COOP_C7 @$SECURITE/10_c7_politiques.sql > /dev/null
  essai C7_AGENT_LAVAL @c7_3_autre_profil.sql "Laval 2"

  echo; echo "################ retour arriere cible"
  printf "CREATE OR REPLACE FUNCTION REGLE_ETRANGERE(s VARCHAR2, o VARCHAR2) RETURN VARCHAR2 IS BEGIN RETURN NULL; END;\n/\nEXIT\n" > /tmp/c7/x.sql
  sql COOP_C7 @/tmp/c7/x.sql > /dev/null
  admin @c7_politique_etrangere.sql CREER </dev/null || ko=1
  t=$(verifier); [ $? != 0 ] && grep -q 'ECART COMMANDE.POLITIQUE_ETRANGERE' <<< "$t"; constat $? "A la verification signale une politique en trop"
  desactiver || ko=1
  admin @c7_politique_etrangere.sql CONTROLER </dev/null; constat $? "G retrait limite aux quatre politiques C7"
  essai C7_AGENT_ANGERS @c7_1_avant.sql
  abus REVOKE

  echo; echo "################ nettoyage du jeu d'essai"
  printf "DROP TRIGGER C7_INSCRIRE_GROUPE;\nEXIT\n" > /tmp/c7/x.sql; sql COOP_C7 @/tmp/c7/x.sql > /dev/null
  sql COOP_C7 @../c1_c2_nettoyage.sql
  t=$(sql COOP_C7 @c7_empreinte.sql); [[ "$t" == "COMMANDE=0/0 GROUPE=0/0 AUDIT=0/0 PANIER=0/0"*"INVALIDES=0" ]]
  constat $? "G aucune donnee d'essai restante"
  [ $ko = 0 ] && echo "C7 lanceur : les $nb controles sont passes."
  return $ko
}

capture() {
  [ -f "../captures/$2.sql" ] && [ -n "$(mdp "$1")" ] || { echo "Compte ou demonstration inconnus : $1 $2"; return 2; }
  sqlplus -L "$1/$(mdp "$1")@//localhost/$SERVICE_BASE" @../captures/session.sql "$2" </dev/null
}
supprimer() { admin @$OUTILS/supprimer_comptes.sql C7 </dev/null && vider_acces; }
empreinte() { bash ../../concurrency/executer_c4.sh empreinte; }

indisponible() {   # Oracle 11g XE
  local t code=0
  admin @$OUTILS/proprietaire_jetable.sql C7 </dev/null || return 1
  vider_acces
  admin @c7_indisponible.sql </dev/null || code=1
  t=$(activer); [ $? != 0 ] && grep -q 'ORA-20910' <<< "$t" || code=1
  grep 'ORA-20910' <<< "$t"
  return $code
}

tout() {
  local etat_avant etat_apres total=0 fin="C7 : tous les tests sont passes."
  etat_avant=$(empreinte)
  if [ "$SERVICE_BASE" = XE ]; then
    fin="C7 : NON DISPONIBLE sur Oracle 11g XE, constate. Aucune validation de C7 sur cette version."
    indisponible || total=1
  else
    { installer && tester; } || total=1
  fi
  echo; echo "################ FIN"
  secrets_absents $(cut -d' ' -f2 "$ACCES") "$APP_USER_PASSWORD" || total=1
  supprimer || total=1
  etat_apres=$(empreinte)
  echo "Schema $APP_USER avant : $etat_avant"
  echo "Schema $APP_USER apres : $etat_apres"
  if [[ "$etat_avant" == CLIENT_SOURCE=* && "$etat_avant" = "$etat_apres" ]]; then echo "OK : donnees du projet inchangees."
  else echo "ECART : donnees du projet modifiees ou empreinte illisible"; total=1; fi
  if [ $total = 0 ]; then echo "$fin"; else echo "C7 : ECHEC"; fi
  return $total
}

case "${1:-} ${2:-}" in
  "tout "|"installer "|"tester "|"activer "|"verifier "|"desactiver "|"matrice "|"supprimer ") "$1" ;;
  "abus GRANT"|"abus REVOKE") abus "$2" ;;
  "capture "?*) capture "$2" "${3:?demonstration manquante}" ;;
  *) sed -n '2,13p' "$0"; exit 2 ;;
esac
