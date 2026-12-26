/*
 * noms_securite.sql <LISTER|ROLES|COMPTE> <noms separes par des virgules> <role>
 * ADMINISTRATEUR, lecture seule. Un role ou un compte n'est jamais modifie ici.
 *   LISTER  noms deja pris dans la base, avec leur numero interne
 *   ROLES   les quatre roles viennent d'etre crees : seul droit, CREATE SESSION
 *   COMPTE  le compte vient d'etre cree : ouvert, un seul role, aucun droit direct
 */
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_nb      PLS_INTEGER := 0;
    v_attendu PLS_INTEGER := REGEXP_COUNT('&2', ',') + 1;
    v_ko      NUMBER := 0;
    v_n       NUMBER;
BEGIN
    FOR u IN (SELECT name, user#, type#, TO_CHAR(ctime, 'DD/MM/YYYY HH24:MI:SS') AS cree FROM SYS.USER$
               WHERE INSTR(',&2,', ',' || name || ',') > 0 ORDER BY name) LOOP
        v_nb := v_nb + 1;
        IF '&1' = 'LISTER' THEN
            DBMS_OUTPUT.PUT_LINE('PRESENT ' || CASE u.type# WHEN 0 THEN 'role   ' ELSE 'compte ' END || RPAD(u.name, 22)
                || ' numero interne ' || u.user# || ', cree le ' || u.cree);
        ELSE
            SELECT (SELECT COUNT(*) FROM DBA_TAB_PRIVS WHERE grantee = u.name)
                 + (SELECT COUNT(*) FROM DBA_SYS_PRIVS WHERE grantee = u.name
                     AND NOT ('&1' = 'ROLES' AND privilege = 'CREATE SESSION' AND admin_option = 'NO')) INTO v_n FROM DUAL;
            v_ko := v_ko + v_n;
            IF '&1' = 'ROLES' THEN
                SELECT ABS(1 - COUNT(*)) INTO v_n FROM DBA_SYS_PRIVS WHERE grantee = u.name AND privilege = 'CREATE SESSION';
                v_ko := v_ko + v_n + u.type#;
                SELECT COUNT(*) INTO v_n FROM DBA_ROLE_PRIVS WHERE grantee = u.name OR granted_role = u.name;
                v_ko := v_ko + v_n;
            ELSE
                SELECT ABS(1 - COUNT(*)) INTO v_n FROM DBA_USERS
                 WHERE username = u.name AND account_status = 'OPEN' AND authentication_type = 'PASSWORD';
                v_ko := v_ko + v_n;
                SELECT COUNT(CASE WHEN granted_role <> '&3' OR admin_option = 'YES' THEN 1 END)
                     + ABS(1 - COUNT(*)) INTO v_n FROM DBA_ROLE_PRIVS WHERE grantee = u.name;
                v_ko := v_ko + v_n;
            END IF;
        END IF;
    END LOOP;
    IF '&1' <> 'LISTER' AND (v_nb <> v_attendu OR v_ko > 0) THEN
        RAISE_APPLICATION_ERROR(-20908, 'Resultat inattendu pour &2 : ' || v_nb || ' nom(s) sur ' || v_attendu
            || ', ' || v_ko || ' ecart(s) de droits ou d''etat');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Noms controles (&1) : ' || v_attendu || ', presents : ' || v_nb);
END;
/
EXIT
