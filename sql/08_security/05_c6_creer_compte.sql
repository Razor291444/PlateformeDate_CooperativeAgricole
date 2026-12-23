/*
 * 05_c6_creer_compte.sql <compte> <role>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : cree un compte metier et lui donne un role. A lancer par un ADMINISTRATEUR.
 * Le mot de passe est demande sans etre affiche. S'arrete si le nom est pris.
 *
 * Pour un agent de site, le proprietaire du schema ajoute ensuite son site :
 *   INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('<COMPTE>', <id_site>);
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF TAB OFF
WHENEVER SQLERROR EXIT FAILURE
ACCEPT mdp CHAR PROMPT 'Mot de passe : ' HIDE
-- Dans un bloc : en cas d'erreur, SQL*Plus ne reaffiche pas le mot de passe.
DECLARE
    v_compte VARCHAR2(30) := DBMS_ASSERT.SIMPLE_SQL_NAME(UPPER('&1'));
    v_role   VARCHAR2(30) := DBMS_ASSERT.SIMPLE_SQL_NAME(UPPER('&2'));
    v_nb     NUMBER;
BEGIN
    SELECT (SELECT COUNT(*) FROM DBA_USERS WHERE username = v_compte)
         + (SELECT COUNT(*) FROM DBA_ROLES WHERE role = v_compte) INTO v_nb FROM DUAL;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20953, 'Le nom ' || v_compte || ' est deja pris : rien n''est modifie');
    END IF;
    SELECT COUNT(*) INTO v_nb FROM DBA_ROLES WHERE role = v_role;
    IF v_nb = 0 THEN
        RAISE_APPLICATION_ERROR(-20954, 'Role ' || v_role || ' inexistant : lancer 01_c6_roles.sql');
    END IF;
    EXECUTE IMMEDIATE 'CREATE USER ' || v_compte || ' IDENTIFIED BY "' || '&mdp' || '"';
    EXECUTE IMMEDIATE 'GRANT ' || v_role || ' TO ' || v_compte;
    DBMS_OUTPUT.PUT_LINE('Cree : ' || v_compte || ', role ' || v_role);
END;
/
UNDEFINE mdp
