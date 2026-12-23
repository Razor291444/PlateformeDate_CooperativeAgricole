-- definir_mdp.sql <compte> - ADMINISTRATEUR : mot de passe d'un proprietaire
-- jetable (COOP_C4, C5, C6) cree verrouille, saisi avec PASSWORD, puis ouverture.
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR CONTINUE
PASSWORD &1
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_type DBA_USERS.authentication_type%TYPE;
BEGIN
    SELECT authentication_type INTO v_type FROM DBA_USERS WHERE username = '&1';
    IF v_type <> 'PASSWORD' THEN
        RAISE_APPLICATION_ERROR(-20938, 'Mot de passe de &1 refuse : compte laisse verrouille');
    END IF;
    EXECUTE IMMEDIATE 'ALTER USER &1 ACCOUNT UNLOCK';
END;
/
EXIT
