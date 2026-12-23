-- c6_mdp_proprietaire.sql - ADMINISTRATEUR : mot de passe de COOP_C6, saisi avec
-- PASSWORD comme dans 05_c6_creer_compte.sql, puis ouverture du compte.
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR CONTINUE
PASSWORD COOP_C6
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_type DBA_USERS.authentication_type%TYPE;
BEGIN
    SELECT authentication_type INTO v_type FROM DBA_USERS WHERE username = 'COOP_C6';
    IF v_type <> 'PASSWORD' THEN
        RAISE_APPLICATION_ERROR(-20938, 'Mot de passe de COOP_C6 refuse : compte laisse verrouille');
    END IF;
    EXECUTE IMMEDIATE 'ALTER USER COOP_C6 ACCOUNT UNLOCK';
END;
/
EXIT
