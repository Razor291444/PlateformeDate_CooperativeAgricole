/*
 * 05_c6_creer_compte.sql <compte> <role>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : cree un compte metier et lui donne un role. A lancer par un ADMINISTRATEUR.
 * S'arrete si le nom est pris ou si le role n'existe pas.
 *
 * Le mot de passe est saisi deux fois avec la commande PASSWORD de SQL*Plus. Il
 * n'est jamais copie dans une variable &, une chaine ou un bloc PL/SQL : une
 * apostrophe ou un autre caractere special ne peut donc ni casser ni modifier
 * une instruction, et rien n'apparait dans un message d'erreur ou dans V$SQL.
 *
 * Ordre : 1. compte verrouille, sans mot de passe ; 2. saisie ; 3. ouverture du
 * compte si Oracle a accepte le mot de passe, sinon suppression.
 *
 * Pour un agent de site, le proprietaire du schema ajoute ensuite son site :
 *   INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('<COMPTE>', <id_site>);
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF TAB OFF
WHENEVER SQLERROR EXIT FAILURE
VARIABLE numero NUMBER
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
    EXECUTE IMMEDIATE 'CREATE USER ' || v_compte || ' IDENTIFIED EXTERNALLY ACCOUNT LOCK';
    BEGIN
        EXECUTE IMMEDIATE 'GRANT ' || v_role || ' TO ' || v_compte;
    EXCEPTION
        WHEN OTHERS THEN
            EXECUTE IMMEDIATE 'DROP USER ' || v_compte;
            RAISE;
    END;
    -- Numero interne : la suite n'agit que sur le compte cree ci-dessus.
    SELECT user_id INTO :numero FROM DBA_USERS WHERE username = v_compte;
END;
/

PROMPT Mot de passe de &1 : guillemet double non pris en charge, 30 octets au plus sur 11g.
WHENEVER SQLERROR CONTINUE
PASSWORD &1
WHENEVER SQLERROR EXIT FAILURE

DECLARE
    v_compte DBA_USERS.username%TYPE;
    v_type   DBA_USERS.authentication_type%TYPE;
BEGIN
    SELECT username, authentication_type INTO v_compte, v_type FROM DBA_USERS WHERE user_id = :numero;
    IF v_type <> 'PASSWORD' THEN
        EXECUTE IMMEDIATE 'DROP USER "' || v_compte || '"';
        RAISE_APPLICATION_ERROR(-20937, 'Mot de passe refuse, voir le message ci-dessus : compte '
            || v_compte || ' retire');
    END IF;
    EXECUTE IMMEDIATE 'ALTER USER "' || v_compte || '" ACCOUNT UNLOCK';
    DBMS_OUTPUT.PUT_LINE('Cree : ' || v_compte || ', role ' || UPPER('&2'));
END;
/
EXIT
