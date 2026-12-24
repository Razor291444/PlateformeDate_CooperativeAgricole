-- c8_copies_refusees.sql - COMPTE METIER : aucune copie L5 ou L6 ne lui est ouverte,
-- alors que C7 ne les filtrerait pas.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    refus('vue materialisee', 'SELECT COUNT(*) FROM COOP.MV_CA_SITE_MOIS', -942);
    refus('vue globale', 'SELECT COUNT(*) FROM COOP.V_COMMANDE_GLOBALE', -942);
    refus('lien de base', 'SELECT COUNT(*) FROM COMMANDE@L_LAVAL', -2019);
    FOR s IN (SELECT COLUMN_VALUE AS site FROM TABLE(SYS.ODCIVARCHAR2LIST('SITE_ANGERS', 'SITE_LAVAL', 'SITE_LEMANS'))) LOOP
        refus(s.site || ', commandes', 'SELECT COUNT(*) FROM ' || s.site || '.COMMANDE', -942);
        refus(s.site || ', fiches client', 'SELECT COUNT(*) FROM ' || s.site || '.CLIENT_SOURCE', -942);
        refus(s.site || ', copie reduite', 'SELECT COUNT(*) FROM ' || s.site || '.CLIENT_REDUIT', -942);
    END LOOP;
    bilan;
END;
/
EXIT
