-- c7_politique_etrangere.sql <CREER|CONTROLER> - ADMINISTRATEUR : politique d'un
-- autre auteur sur COMMANDE. 13_c7_desactiver.sql doit la conserver.
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_nb NUMBER;
BEGIN
    IF '&1' = 'CREER' THEN
        DBMS_RLS.ADD_POLICY(object_schema => 'COOP_C7', object_name => 'COMMANDE', policy_name => 'POLITIQUE_ETRANGERE',
            function_schema => 'COOP_C7', policy_function => 'REGLE_ETRANGERE', statement_types => 'SELECT');
    ELSE
        SELECT COUNT(*) INTO v_nb FROM DBA_POLICIES WHERE object_owner = 'COOP_C7';
        IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20915, v_nb || ' politique(s), 1 attendue'); END IF;
        SELECT COUNT(*) INTO v_nb FROM DBA_POLICIES
         WHERE object_owner = 'COOP_C7' AND policy_name = 'POLITIQUE_ETRANGERE' AND enable = 'YES';
        IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20915, 'La politique etrangere a disparu'); END IF;
        DBMS_OUTPUT.PUT_LINE('OK    G politique etrangere conservee et active, politiques C7 retirees');
    END IF;
END;
/
EXIT
