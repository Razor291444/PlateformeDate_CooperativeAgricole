/*
 * proprietaire_jetable.sql <suffixe> - ADMINISTRATEUR : cree COOP_<suffixe>,
 * verrouille et sans mot de passe, avec un registre des comptes et roles de la
 * demonstration. S'arrete si un seul nom COOP_<suffixe>, <suffixe>_* ou
 * ROLE_<suffixe>_* est deja pris.
 *
 * Le registre note le nom ET le numero interne Oracle : un homonyme cree par
 * quelqu'un d'autre ne sera pas supprime par supprimer_comptes.sql.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_pris VARCHAR2(1000);
BEGIN
    SELECT LISTAGG(name, ', ') WITHIN GROUP (ORDER BY name) INTO v_pris FROM SYS.USER$
     WHERE name = 'COOP_&1' OR name LIKE '&1\_%' ESCAPE '\' OR name LIKE 'ROLE\_&1\_%' ESCAPE '\';
    IF v_pris IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20955, 'Noms deja pris : ' || v_pris || '. Rien n''est cree.');
    END IF;
    EXECUTE IMMEDIATE 'CREATE USER COOP_&1 IDENTIFIED EXTERNALLY ACCOUNT LOCK
                       DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS';
END;
/
CREATE TABLE COOP_&1..ESSAI_REGISTRE (nom VARCHAR2(128 CHAR) PRIMARY KEY, numero NUMBER NOT NULL);
COMMENT ON TABLE COOP_&1..ESSAI_REGISTRE IS 'Demonstration &1 : comptes et roles crees';
INSERT INTO COOP_&1..ESSAI_REGISTRE SELECT name, user# FROM SYS.USER$ WHERE name = 'COOP_&1';
COMMIT;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE TRIGGER, CREATE PROCEDURE TO COOP_&1;
PROMPT OK : proprietaire jetable COOP_&1 cree.
EXIT
