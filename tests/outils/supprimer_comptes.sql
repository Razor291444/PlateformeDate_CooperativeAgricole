/*
 * supprimer_comptes.sql <suffixe> - ADMINISTRATEUR : retire les comptes et roles
 * inscrits au registre avec le meme numero interne, puis COOP_<suffixe>. Tout le
 * reste est conserve et compte a la fin.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    TYPE t_noms IS TABLE OF VARCHAR2(128);
    TYPE t_genres IS TABLE OF NUMBER;
    v_noms     t_noms;
    v_genres   t_genres;
    v_nb       NUMBER;
    v_sessions NUMBER;
    v_trans    NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM DBA_USERS WHERE username = 'COOP_&1';
    IF v_nb = 0 THEN
        DBMS_OUTPUT.PUT_LINE('OK : aucun compte COOP_&1.');
        RETURN;
    END IF;
    SELECT COUNT(*) INTO v_nb FROM DBA_TAB_COMMENTS
     WHERE owner = 'COOP_&1' AND table_name = 'ESSAI_REGISTRE'
       AND comments = 'Demonstration &1 : comptes et roles crees';
    IF v_nb = 0 THEN
        RAISE_APPLICATION_ERROR(-20956, 'COOP_&1 ne vient pas de cette demonstration : rien n''est supprime');
    END IF;
    -- type# : 1 compte, 0 role. SQL dynamique : la table peut ne pas exister.
    EXECUTE IMMEDIATE 'SELECT u.name, u.type# FROM SYS.USER$ u JOIN COOP_&1..ESSAI_REGISTRE r
                           ON r.nom = u.name AND r.numero = u.user#
                        ORDER BY CASE u.name WHEN ''COOP_&1'' THEN 1 ELSE 0 END, u.type# DESC, u.name'
        BULK COLLECT INTO v_noms, v_genres;
    IF v_noms.COUNT = 0 OR v_noms(v_noms.COUNT) <> 'COOP_&1' THEN
        RAISE_APPLICATION_ERROR(-20956, 'COOP_&1 absent de son registre : rien n''est supprime');
    END IF;
    FOR i IN 1 .. 50 LOOP   -- la fermeture d'une session n'est pas instantanee
        EXECUTE IMMEDIATE 'SELECT COUNT(*), COUNT(taddr) FROM V$SESSION
                            WHERE username IN (SELECT nom FROM COOP_&1..ESSAI_REGISTRE)'
            INTO v_sessions, v_trans;
        EXIT WHEN v_sessions = 0;
        DBMS_LOCK.SLEEP(0.1);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Sessions de demonstration ouvertes : ' || v_sessions
        || ', transactions en cours : ' || v_trans);
    IF v_sessions > 0 THEN
        RAISE_APPLICATION_ERROR(-20957, 'Fermer ces sessions avant de supprimer les comptes');
    END IF;
    FOR i IN 1 .. v_noms.COUNT LOOP
        IF v_genres(i) = 0 THEN
            EXECUTE IMMEDIATE 'DROP ROLE "' || v_noms(i) || '"';
        ELSE
            EXECUTE IMMEDIATE 'DROP USER "' || v_noms(i) || '" CASCADE';
        END IF;
        DBMS_OUTPUT.PUT_LINE('Supprime : ' || CASE v_genres(i) WHEN 0 THEN 'role   ' ELSE 'compte ' END || v_noms(i));
    END LOOP;
    SELECT COUNT(*) INTO v_nb FROM SYS.USER$
     WHERE name = 'COOP_&1' OR name LIKE '&1\_%' ESCAPE '\' OR name LIKE 'ROLE\_&1\_%' ESCAPE '\';
    DBMS_OUTPUT.PUT_LINE('Comptes et roles &1 restants : ' || v_nb);
END;
/
EXIT
