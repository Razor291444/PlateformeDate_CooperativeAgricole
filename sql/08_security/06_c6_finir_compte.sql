/*
 * 06_c6_finir_compte.sql <compte> <numero> <VERIFIER|ACTIVER|RETIRER> <role>
 * (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : etapes suivantes de 05_c6_creer_compte.sh, lancees par lui.
 *
 * N'agit que si le nom ET le numero interne sont ceux du compte qui vient d'etre
 * cree. Un homonyme cree par quelqu'un d'autre n'est jamais modifie.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_compte VARCHAR2(30) := DBMS_ASSERT.SIMPLE_SQL_NAME('&1');
    v_role   VARCHAR2(30) := DBMS_ASSERT.SIMPLE_SQL_NAME('&4');
    v_nb     NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM DBA_USERS WHERE username = v_compte AND user_id = &2;
    IF v_nb = 0 THEN
        RAISE_APPLICATION_ERROR(-20939, v_compte || ' n''est pas le compte numero &2 : rien n''est modifie');
    END IF;
    IF '&3' = 'VERIFIER' THEN
        -- Ouvert sans aucun droit, pas meme CREATE SESSION : inutilisable en l'etat.
        SELECT (SELECT COUNT(*) FROM DBA_ROLE_PRIVS WHERE grantee = v_compte)
             + (SELECT COUNT(*) FROM DBA_SYS_PRIVS WHERE grantee = v_compte) INTO v_nb FROM DUAL;
        IF v_nb > 0 THEN
            RAISE_APPLICATION_ERROR(-20939, v_compte || ' a deja des droits : verification refusee');
        END IF;
        EXECUTE IMMEDIATE 'ALTER USER ' || v_compte || ' ACCOUNT UNLOCK';
    ELSIF '&3' = 'ACTIVER' THEN
        EXECUTE IMMEDIATE 'GRANT ' || v_role || ' TO ' || v_compte;
        DBMS_OUTPUT.PUT_LINE('Cree : ' || v_compte || ', role ' || v_role || ', mot de passe verifie');
    ELSIF '&3' = 'RETIRER' THEN
        EXECUTE IMMEDIATE 'DROP USER ' || v_compte;
        DBMS_OUTPUT.PUT_LINE('Compte ' || v_compte || ' retire.');
    ELSE
        RAISE_APPLICATION_ERROR(-20939, 'Etape inconnue : &3');
    END IF;
END;
/
EXIT
