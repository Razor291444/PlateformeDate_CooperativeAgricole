/*
 * a6_acces_refuse_test.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : un compte metier ne lit pas MV_CA_SITE_MOIS tant qu'aucun droit n'est
 * donne. A lancer avec ce compte : @a6_acces_refuse_test.sql <SCHEMA_PROPRIETAIRE>
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_nb NUMBER;
BEGIN
    BEGIN
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM &1..MV_CA_SITE_MOIS' INTO v_nb;
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE NOT IN (-942, -1031, -41900) THEN RAISE; END IF;
            DBMS_OUTPUT.PUT_LINE('OK    ' || RPAD(USER, 16) || ' refuse : ' || SUBSTR(SQLERRM, 1, 90));
            RETURN;
    END;
    RAISE_APPLICATION_ERROR(-20617, 'ECART : ' || USER || ' lit ' || v_nb || ' lignes de la vue');
END;
/
