-- c7_connexion.sql - affiche le compte, le service, la version et les roles actifs.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_roles   VARCHAR2(400);
    v_version VARCHAR2(200);
BEGIN
    SELECT LISTAGG(role, ', ') WITHIN GROUP (ORDER BY role) INTO v_roles FROM SESSION_ROLES;
    SELECT banner INTO v_version FROM V$VERSION WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE('Compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ', service '
        || SYS_CONTEXT('USERENV', 'SERVICE_NAME') || ', connexion n. ' || SYS_CONTEXT('USERENV', 'SESSIONID')
        || ', roles actifs : ' || NVL(v_roles, 'aucun'));
    DBMS_OUTPUT.PUT_LINE(v_version);
END;
/
