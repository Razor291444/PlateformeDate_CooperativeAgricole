/*
 * c8_droit_temporaire.sql <GRANT|REVOKE> - PROPRIETAIRE. Seul moyen de prouver C7
 * sur les vraies donnees : un droit de lecture donne un instant a AGENT_ANGERS,
 * puis retire. La matrice des droits est controlee ensuite.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
BEGIN
    FOR t IN (SELECT 'COMMANDE' AS nom FROM DUAL UNION ALL SELECT 'CLIENT_SOURCE' FROM DUAL) LOOP
        EXECUTE IMMEDIATE '&1 SELECT ON ' || t.nom || CASE '&1' WHEN 'GRANT' THEN ' TO' ELSE ' FROM' END || ' AGENT_ANGERS';
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Droit temporaire : &1');
END;
/
EXIT
