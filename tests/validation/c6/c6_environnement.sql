/*
 * c6_environnement.sql - ADMINISTRATEUR : cree le proprietaire jetable COOP_C6.
 * S'arrete si un seul des noms prevus pour la demonstration est deja pris.
 *
 * ESSAI_C6_REGISTRE note le nom ET le numero interne Oracle de chaque compte et
 * role cree ici. Un homonyme cree plus tard aurait un autre numero : il ne
 * serait pas supprime par c6_supprimer.sql.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_pris VARCHAR2(400);
BEGIN
    SELECT LISTAGG(name, ', ') WITHIN GROUP (ORDER BY name) INTO v_pris
      FROM SYS.USER$
     WHERE name IN ('COOP_C6', 'C6_ANALYSTE', 'C6_AGENT_ANGERS', 'C6_AGENT_LAVAL', 'C6_OPERATEUR',
                    'C6_AUDITEUR', 'ROLE_C6_ANALYSTE', 'ROLE_C6_AGENT_SITE', 'ROLE_C6_OPERATEUR',
                    'ROLE_C6_AUDITEUR')
        OR name LIKE 'C6\_MDP\_%' ESCAPE '\';
    IF v_pris IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20955, 'Noms deja pris : ' || v_pris || '. Rien n''est cree.');
    END IF;
    -- Verrouille et sans mot de passe : c6_mdp_proprietaire.sql s'en charge.
    EXECUTE IMMEDIATE 'CREATE USER COOP_C6 IDENTIFIED EXTERNALLY ACCOUNT LOCK
                       DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS';
END;
/
CREATE TABLE COOP_C6.ESSAI_C6_REGISTRE (
    nom    VARCHAR2(128 CHAR) PRIMARY KEY,
    numero NUMBER NOT NULL
);
COMMENT ON TABLE COOP_C6.ESSAI_C6_REGISTRE IS 'Demonstration C6 : comptes et roles crees';
INSERT INTO COOP_C6.ESSAI_C6_REGISTRE SELECT name, user# FROM SYS.USER$ WHERE name = 'COOP_C6';
COMMIT;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE TRIGGER, CREATE PROCEDURE TO COOP_C6;
PROMPT OK : proprietaire jetable COOP_C6 cree.
