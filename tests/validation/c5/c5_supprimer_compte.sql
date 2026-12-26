/*
 * c5_supprimer_compte.sql - supprime COOP_C5 s'il porte le marqueur de
 * c5_compte.sql et s'il ne reste ni session ni transaction ouverte.
 */
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_compte       NUMBER;
    v_marqueur     NUMBER;
    v_sessions     NUMBER;
    v_transactions NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_compte FROM DBA_USERS WHERE username = 'COOP_C5';
    IF v_compte = 0 THEN
        DBMS_OUTPUT.PUT_LINE('OK : aucun compte COOP_C5.');
        RETURN;
    END IF;
    SELECT COUNT(*) INTO v_marqueur FROM DBA_TAB_COMMENTS
     WHERE owner = 'COOP_C5' AND table_name = 'ESSAI_C5_MARQUEUR'
       AND comments = 'Compte jetable des tests C5';
    IF v_marqueur = 0 THEN
        RAISE_APPLICATION_ERROR(-20933, 'Le compte COOP_C5 ne vient pas des tests C5 : rien n''est supprime');
    END IF;
    FOR i IN 1 .. 50 LOOP   -- la fermeture d'une session n'est pas instantanee
        SELECT COUNT(*), COUNT(taddr) INTO v_sessions, v_transactions
          FROM V$SESSION WHERE username = 'COOP_C5';
        EXIT WHEN v_sessions = 0;
        DBMS_LOCK.SLEEP(0.1);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Sessions COOP_C5 ouvertes : ' || v_sessions
        || ', transactions en cours : ' || v_transactions);
    IF v_sessions > 0 THEN
        RAISE_APPLICATION_ERROR(-20934, 'Fermer les sessions COOP_C5 avant de supprimer le compte');
    END IF;
    EXECUTE IMMEDIATE 'DROP USER COOP_C5 CASCADE';
    DBMS_OUTPUT.PUT_LINE('OK : compte COOP_C5 supprime.');
END;
/
