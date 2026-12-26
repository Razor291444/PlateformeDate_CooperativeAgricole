-- c6_connexion.sql - affiche le compte, le service, la version et les roles actifs.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_roles   VARCHAR2(400);
    v_privs   VARCHAR2(4000);
    v_version VARCHAR2(200);
BEGIN
    SELECT LISTAGG(role, ', ') WITHIN GROUP (ORDER BY role) INTO v_roles FROM SESSION_ROLES;
    SELECT LISTAGG(privilege, ', ') WITHIN GROUP (ORDER BY privilege) INTO v_privs FROM SESSION_PRIVS;
    SELECT banner INTO v_version FROM V$VERSION WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE('Compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ', service '
        || SYS_CONTEXT('USERENV', 'SERVICE_NAME') || ', connexion n. ' || SYS_CONTEXT('USERENV', 'SESSIONID'));
    DBMS_OUTPUT.PUT_LINE(v_version);
    DBMS_OUTPUT.PUT_LINE('Roles actifs : ' || NVL(v_roles, 'aucun') || ' ; privileges systeme : ' || v_privs);
END;
/
