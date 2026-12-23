-- c7_indisponible.sql - ADMINISTRATEUR, Oracle 11g XE : reponse d'Oracle a une
-- vraie demande de politique, sans passer par le controle de 11_c7_activer.sql.
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_banner VARCHAR2(200);
BEGIN
    SELECT banner INTO v_banner FROM V$VERSION WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE(v_banner);
    DBMS_RLS.ADD_POLICY(object_schema => 'COOP_C7', object_name => 'ESSAI_REGISTRE', policy_name => 'C7_ESSAI',
        function_schema => 'COOP_C7', policy_function => 'REGLE');
    RAISE_APPLICATION_ERROR(-20916, 'Politique acceptee : revoir la conclusion sur cette version');
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE <> -439 THEN RAISE; END IF;
        DBMS_OUTPUT.PUT_LINE('OK    A refus d''Oracle : ' || SQLERRM);
END;
/
EXIT
