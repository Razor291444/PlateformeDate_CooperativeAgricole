-- c8_analyste.sql - ANALYSTE_COOP, apres la reservation de l'operateur (3 commandes).
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    lit('commandes confirmees : C3 (340714) + 3 d''essai', 'SELECT SUM(commandes_confirmees) FROM COOP.V_STAT_VENTES', '340717');
    lit('chiffre d''affaires C5 par site, essai compris', 'SELECT LISTAGG(ville || '' '' || ca, '', '') WITHIN GROUP (ORDER BY ville)
          FROM (SELECT ville, SUM(chiffre_affaires) AS ca FROM COOP.V_STAT_VENTES GROUP BY ville)',
        'Angers 9231012.5, Laval 4415758, Le Mans 6391497');
    refus('table des clients', 'SELECT COUNT(*) FROM COOP.CLIENT_SOURCE', -942);
    refus('package', appel(1, 1, 1), -6550, 'PLS-00201');
    bilan;
END;
/
EXIT
