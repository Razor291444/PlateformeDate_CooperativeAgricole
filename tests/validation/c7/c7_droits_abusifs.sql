/*
 * c7_droits_abusifs.sql <GRANT|REVOKE> - COOP_C7 : simule des droits donnes par
 * erreur, en plus des roles C6. Retires a la fin ; la matrice C6 est controlee
 * avant et apres.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_mot VARCHAR2(4) := CASE '&1' WHEN 'GRANT' THEN 'TO' WHEN 'REVOKE' THEN 'FROM' END;
    PROCEDURE droit(p_droits VARCHAR2, p_objet VARCHAR2, p_compte VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE '&1 ' || p_droits || ' ON ' || p_objet || ' ' || v_mot || ' ' || p_compte;
    END;
BEGIN
    droit('SELECT, INSERT, UPDATE, DELETE', 'COMMANDE', 'C7_AGENT_ANGERS');
    droit('SELECT, UPDATE', 'PANIER', 'C7_AGENT_ANGERS');
    droit('SELECT', 'CLIENT_SOURCE', 'C7_AGENT_ANGERS');
    droit('SELECT', 'PERSONNE', 'C7_AGENT_ANGERS');
    droit('SELECT', 'V_COMMANDE_OPERATEUR', 'C7_AGENT_ANGERS');
    droit('EXECUTE', 'PKG_COMMANDE_GROUPEE', 'C7_AGENT_ANGERS');
    droit('SELECT', 'COMMANDE', 'C7_AGENT_LAVAL');
    droit('SELECT', 'CLIENT_SOURCE', 'C7_AGENT_LAVAL');
    droit('SELECT', 'COMMANDE', 'C7_ANALYSTE');
    droit('SELECT', 'CLIENT_SOURCE', 'C7_ANALYSTE');
    droit('SELECT', 'COMMANDE', 'C7_AUDITEUR');
    DBMS_OUTPUT.PUT_LINE('Droits abusifs : &1');
END;
/
EXIT
