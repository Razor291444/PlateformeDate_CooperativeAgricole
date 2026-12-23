/*
 * c5_3_nettoyage.sql - troisieme connexion : etat final valide, puis nettoyage
 * par le script commun et verification qu'il ne reste rien.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200 TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
EXEC C5_OUTILS.connexion
EXEC C5_OUTILS.verifier('Etat valide final', 'groupes 2, commandes 5, traces 8', C5_OUTILS.compte)
EXEC C5_OUTILS.verifier('Places finales', 'Angers 0/10, Laval 5/5, Le Mans 3/3', C5_OUTILS.places)
@../c1_c2_nettoyage.sql
DECLARE
    v_reste NUMBER;
BEGIN
    C5_OUTILS.identique('Apres nettoyage : tables vides', 'G[] C[] T[]', C5_OUTILS.contenu);
    SELECT (SELECT COUNT(*) FROM PANIER) + (SELECT COUNT(*) FROM CLIENT_SOURCE)
         + (SELECT COUNT(*) FROM PERSONNE)
         + (SELECT COUNT(*) FROM USER_TABLES WHERE table_name = 'ESSAI_C1C2_GROUPE')
      INTO v_reste FROM DUAL;
    C5_OUTILS.verifier('Apres nettoyage : paniers, clients, personnes, registre', '0', TO_CHAR(v_reste));
END;
/
EXEC C5_OUTILS.bilan('connexion 3 (nettoyage)')
