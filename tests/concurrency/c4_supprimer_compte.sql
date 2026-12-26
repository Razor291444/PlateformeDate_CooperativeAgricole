/*
 * c4_supprimer_compte.sql - supprime COOP_C4, seulement si son registre prouve
 * qu'il a ete cree par c4_compte.sql et si plus aucune session ne l'utilise.
 */
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_compte   NUMBER;
    v_registre NUMBER;
    v_sessions NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_compte FROM DBA_USERS WHERE username = 'COOP_C4';
    IF v_compte = 0 THEN
        DBMS_OUTPUT.PUT_LINE('OK : aucun compte COOP_C4.');
        RETURN;
    END IF;
    SELECT COUNT(*) INTO v_registre
      FROM DBA_TAB_COMMENTS
     WHERE owner = 'COOP_C4' AND table_name = 'ESSAI_C4_GROUPE'
       AND comments = 'Demonstration C4 : groupes crees par les sessions A et B';
    IF v_registre = 0 THEN
        RAISE_APPLICATION_ERROR(-20940, 'Le compte COOP_C4 ne vient pas de cette demonstration : rien n''est supprime');
    END IF;
    SELECT COUNT(*) INTO v_sessions FROM V$SESSION WHERE username = 'COOP_C4';
    IF v_sessions > 0 THEN
        RAISE_APPLICATION_ERROR(-20941, v_sessions || ' session(s) COOP_C4 encore ouverte(s) : les fermer');
    END IF;
    EXECUTE IMMEDIATE 'DROP USER COOP_C4 CASCADE';
    DBMS_OUTPUT.PUT_LINE('OK : compte COOP_C4 supprime, aucune session restante.');
END;
/
