/*
 * 05_c6_creer_compte.sql <compte> <role>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : premiere etape de 05_c6_creer_compte.sh, a utiliser de preference.
 * Lance seul par un ADMINISTRATEUR, il laisse un compte VERROUILLE et SANS ROLE.
 *
 * Le mot de passe est saisi avec la commande PASSWORD de SQL*Plus. Il n'est
 * jamais copie dans une variable &, une chaine ou un bloc PL/SQL : une apostrophe
 * ne peut ni casser ni modifier une instruction, et rien n'apparait dans un
 * message d'erreur ou dans V$SQL.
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
    -- Numero interne : la suite n'agit que sur le compte cree ci-dessus.
    SELECT user_id INTO :numero FROM DBA_USERS WHERE username = v_compte;
END;
/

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
        RAISE_APPLICATION_ERROR(-20937, 'Mot de passe refuse par Oracle, compte retire');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Numero interne : ' || :numero);
    DBMS_OUTPUT.PUT_LINE('Compte ' || v_compte || ' VERROUILLE et sans role. Etape restante : verifier la');
    DBMS_OUTPUT.PUT_LINE('connexion, puis accorder le role (fait par 05_c6_creer_compte.sh).');
END;
/
EXIT
