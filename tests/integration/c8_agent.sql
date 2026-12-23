-- c8_agent.sql <ville> <commandes attendues> <paniers attendus> <essai attendu> -
-- agent de site, apres la reservation de l'operateur.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    lit('commandes visibles', 'SELECT COUNT(*) || '' : '' || MIN(ville) || '' a '' || MAX(ville) FROM COOP.V_COMMANDE_SITE', '&2 : &1 a &1');
    lit('paniers visibles', 'SELECT COUNT(*) || '' : '' || MIN(ville) || '' a '' || MAX(ville) FROM COOP.V_PANIER_SITE', '&3 : &1 a &1');
    lit('groupe de l''operateur, sa part seulement', essai('V_COMMANDE_SITE'), '&4');
    refus('table COMMANDE', 'SELECT COUNT(*) FROM COOP.COMMANDE', -942);
    refus('coordonnees des clients', 'SELECT COUNT(email_source) FROM COOP.CLIENT_SOURCE', -942);
    refus('vue de tous les sites', 'SELECT COUNT(*) FROM COOP.V_COMMANDE_OPERATEUR', -942);
    refus('package multi-sites', appel(1, 1, 1), -6550, 'PLS-00201: identifier ''COOP.PKG_COMMANDE_GROUPEE''');
    bilan;
END;
/
EXIT
