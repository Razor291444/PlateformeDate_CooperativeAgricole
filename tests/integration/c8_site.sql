-- c8_site.sql <commandes> <fiches completes> <autre site> - COMPTE TECHNIQUE DE SITE :
-- il lit ses fragments, ni ceux d'un autre site, ni la base centrale.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    lit('ses commandes', 'SELECT COUNT(*) FROM COMMANDE', '&1');
    lit('ses fiches completes, puis la copie reduite', 'SELECT (SELECT COUNT(*) FROM CLIENT_SOURCE) || '', '' || (SELECT COUNT(*) FROM CLIENT_REDUIT) FROM DUAL', '&2, 20537');
    refus('commandes de &3', 'SELECT COUNT(*) FROM &3..COMMANDE', -942);
    refus('fiches client de &3', 'SELECT COUNT(*) FROM &3..CLIENT_SOURCE', -942);
    refus('base centrale', 'SELECT COUNT(*) FROM COOP.COMMANDE', -942);
    refus('vue materialisee', 'SELECT COUNT(*) FROM COOP.MV_CA_SITE_MOIS', -942);
    refus('commande groupee', 'BEGIN COOP.PKG_COMMANDE_GROUPEE.passer_commande(NULL, NULL); END;', -6550);
    bilan;
END;
/
EXIT
