-- privileges_proprietaire.sql - PROPRIETAIRE : droits necessaires a l'installation.
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_manque VARCHAR2(400);
BEGIN
    SELECT LISTAGG(p.nom, ', ') WITHIN GROUP (ORDER BY p.nom) INTO v_manque
      FROM (SELECT 'CREATE TABLE' AS nom FROM DUAL UNION ALL SELECT 'CREATE VIEW' FROM DUAL
            UNION ALL SELECT 'CREATE SEQUENCE' FROM DUAL UNION ALL SELECT 'CREATE TRIGGER' FROM DUAL
            UNION ALL SELECT 'CREATE PROCEDURE' FROM DUAL) p
     WHERE p.nom NOT IN (SELECT privilege FROM SESSION_PRIVS);
    IF v_manque IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20905, 'Droits manquants pour ' || USER || ' : ' || v_manque);
    END IF;
    DBMS_OUTPUT.PUT_LINE('Connexion de ' || USER || ' : droits de creation presents');
END;
/
EXIT
