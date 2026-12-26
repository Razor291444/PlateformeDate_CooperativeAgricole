/*
 * 13_c7_desactiver.sql <proprietaire>  (Ahmed Moubarak LAHLYAL - membre C)
 * C7 : retour arriere. A lancer par un ADMINISTRATEUR. Ne retire que les
 * politiques du schema dont le nom ET la fonction sont ceux de C7.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_nb PLS_INTEGER := 0;
BEGIN
    FOR p IN (SELECT object_name, policy_name FROM DBA_POLICIES
               WHERE object_owner = '&1' AND pf_owner = '&1' AND package = 'PKG_C7_SECURITE'
                 AND policy_name IN ('C7_COMMANDE_SITE', 'C7_PANIER_SITE', 'C7_CLIENT_CONTACT', 'C7_PERSONNE_CONTACT')
               ORDER BY policy_name) LOOP
        DBMS_RLS.DROP_POLICY('&1', p.object_name, p.policy_name);
        v_nb := v_nb + 1;
        DBMS_OUTPUT.PUT_LINE('Retiree : ' || p.policy_name || ' sur ' || p.object_name);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('C7 : ' || v_nb || ' politique(s) retiree(s).');
    SELECT COUNT(*) INTO v_nb FROM DBA_POLICIES WHERE object_owner = '&1';
    DBMS_OUTPUT.PUT_LINE('Autres politiques du schema, conservees : ' || v_nb);
END;
/
EXIT
