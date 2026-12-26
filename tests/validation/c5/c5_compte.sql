/*
 * c5_compte.sql - cree le compte jetable COOP_C5, lance par executer_c5.sh avec
 * SYSDBA. Les erreurs volontaires de C5 restent dans ce compte. La table
 * ESSAI_C5_MARQUEUR prouve que le compte vient d'ici : sans elle,
 * c5_supprimer_compte.sql refuse de le supprimer. Il est cree verrouille et sans
 * mot de passe ; tests/outils/definir_mdp.sql s'en charge ensuite.
 */
SET VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM DBA_USERS WHERE username = 'COOP_C5';
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20932, 'Le compte COOP_C5 existe deja : lancer "supprimer" s''il vient d''un essai interrompu');
    END IF;
    EXECUTE IMMEDIATE 'CREATE USER COOP_C5 IDENTIFIED EXTERNALLY ACCOUNT LOCK
                       DEFAULT TABLESPACE USERS QUOTA UNLIMITED ON USERS';
END;
/
CREATE TABLE COOP_C5.ESSAI_C5_MARQUEUR (cree_le DATE DEFAULT SYSDATE);
COMMENT ON TABLE COOP_C5.ESSAI_C5_MARQUEUR IS 'Compte jetable des tests C5';
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE TRIGGER, CREATE PROCEDURE TO COOP_C5;
PROMPT OK : compte jetable COOP_C5 cree.
