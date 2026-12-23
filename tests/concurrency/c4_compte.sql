/*
 * c4_compte.sql - cree le compte jetable COOP_C4 de la demonstration.
 * Lance par executer_c4.sh avec SYSDBA ; la variable mdp vient de
 * l'environnement du conteneur et n'est jamais affichee.
 *
 * Le registre est cree en premier : son commentaire prouve que le compte vient
 * de cette demonstration. c4_supprimer_compte.sql refuse de supprimer un compte
 * COOP_C4 qui ne le porte pas.
 */
SET VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
-- Dans un bloc : en cas d'erreur, SQL*Plus n'en reaffiche que la premiere ligne,
-- jamais le mot de passe.
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM DBA_USERS WHERE username = 'COOP_C4';
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20949, 'Le compte COOP_C4 existe deja : lancer "supprimer" s''il vient d''un essai interrompu');
    END IF;
    EXECUTE IMMEDIATE 'CREATE USER COOP_C4 IDENTIFIED BY "' || '&mdp'
        || '" DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS';
END;
/
CREATE TABLE COOP_C4.ESSAI_C4_GROUPE (
    id_groupe NUMBER(19,0) PRIMARY KEY,
    role      VARCHAR2(1 CHAR) NOT NULL
);
COMMENT ON TABLE COOP_C4.ESSAI_C4_GROUPE IS
    'Demonstration C4 : groupes crees par les sessions A et B';

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE TRIGGER, CREATE PROCEDURE TO COOP_C4;
-- Points de rendez-vous (DBMS_PIPE) et observation des verrous.
GRANT EXECUTE ON SYS.DBMS_PIPE TO COOP_C4;
GRANT EXECUTE ON SYS.DBMS_LOCK TO COOP_C4;
GRANT SELECT ON SYS.V_$SESSION TO COOP_C4;
GRANT SELECT ON SYS.V_$TRANSACTION TO COOP_C4;
GRANT SELECT ON SYS.V_$LOCKED_OBJECT TO COOP_C4;
GRANT SELECT ON SYS.V_$VERSION TO COOP_C4;
PROMPT OK : compte jetable COOP_C4 cree.
