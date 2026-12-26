/*
 * 00_installer_c1_c2.sql  (Ahmed Moubarak LAHLYAL - membre C)
 * Installe C1 (audit) et C2 (package de commande groupee), dans l'ordre.
 *
 * Prerequis, dans le meme schema :
 *   1. schema de Ruben   : sql/01_schema/01_schema_oracle.sql
 *                          (ou 00_compat_11g.sql A LA PLACE sur Oracle 11g)
 *   2. donnees de Yasmine : sql/02_loading/03_load_target.sql termine
 *   3. privileges CREATE TABLE, SEQUENCE, TRIGGER et PROCEDURE
 *
 * Installer APRES le chargement : sinon le trigger d'audit tracerait chaque
 * ligne historique et les sequences partiraient de 1.
 * Le script peut etre relance : il conserve le journal existant.
 */
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT === Controle des prerequis ===
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb
      FROM USER_TABLES
     WHERE table_name IN ('SITE', 'PERSONNE', 'CLIENT_SOURCE',
                          'PANIER', 'GROUPE', 'COMMANDE');
    IF v_nb <> 6 THEN
        RAISE_APPLICATION_ERROR(-20970, 'Prerequis : les 6 tables du schema sont absentes');
    END IF;

    -- Le chargement desactive des triggers : ils doivent etre reactives.
    SELECT COUNT(*) INTO v_nb
      FROM USER_TRIGGERS t
      JOIN USER_OBJECTS o
        ON o.object_name = t.trigger_name AND o.object_type = 'TRIGGER'
     WHERE t.trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE', 'TRG_PANIER_GARDE')
       AND t.status = 'ENABLED'
       AND o.status = 'VALID';
    IF v_nb <> 3 THEN
        RAISE_APPLICATION_ERROR(-20971,
            'Prerequis : TRG_CMD_R08, TRG_CMD_CAPACITE et TRG_PANIER_GARDE doivent etre actifs et valides');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : 6 tables et 3 triggers existants actifs.');
END;
/

@@01_c1_audit_commande.sql
@@02_c2_sequences.sql
@@03_c2_pkg_commande_groupee_spec.sql
@@04_c2_pkg_commande_groupee_body.sql
@@05_verifier_c1_c2.sql
