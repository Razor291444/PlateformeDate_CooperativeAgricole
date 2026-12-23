/*
 * 05_verifier_c1_c2.sql - compilation, validite et activation des objets.
 * Echoue si un objet attendu est absent, invalide ou desactive.
 */
SET SERVEROUTPUT ON
SET LINESIZE 160
SET TAB OFF
SET PAGESIZE 100
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT === Verification de l'installation C1-C2 ===

COLUMN object_name FORMAT A24
COLUMN object_type FORMAT A14
COLUMN trigger_name FORMAT A20
COLUMN triggering_event FORMAT A28
COLUMN table_name FORMAT A12

SELECT object_name, object_type, status
  FROM USER_OBJECTS
 WHERE object_name IN ('AUDIT_COMMANDE', 'SEQ_AUDIT_COMMANDE', 'SEQ_GROUPE',
                       'SEQ_COMMANDE', 'TRG_CMD_AUDIT', 'PKG_COMMANDE_GROUPEE')
 ORDER BY object_type, object_name;

SELECT trigger_name, table_name, triggering_event, status
  FROM USER_TRIGGERS
 WHERE table_name IN ('COMMANDE', 'PANIER')
 ORDER BY trigger_name;

DECLARE
    v_objets   NUMBER;
    v_triggers NUMBER;
    v_erreurs  NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_objets
      FROM USER_OBJECTS
     WHERE status = 'VALID'
       AND (object_name IN ('SEQ_AUDIT_COMMANDE', 'SEQ_GROUPE', 'SEQ_COMMANDE',
                            'TRG_CMD_AUDIT', 'PKG_COMMANDE_GROUPEE')
            OR (object_name = 'AUDIT_COMMANDE' AND object_type = 'TABLE'));
    SELECT COUNT(*) INTO v_triggers
      FROM USER_TRIGGERS
     WHERE status = 'ENABLED'
       AND trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE',
                            'TRG_PANIER_GARDE', 'TRG_CMD_AUDIT');
    SELECT COUNT(*) INTO v_erreurs
      FROM USER_ERRORS
     WHERE name IN ('TRG_CMD_AUDIT', 'PKG_COMMANDE_GROUPEE',
                    'TRG_CMD_R08', 'TRG_CMD_CAPACITE', 'TRG_PANIER_GARDE');

    -- 7 objets : table, 3 sequences, trigger, specification et corps.
    IF v_objets <> 7 OR v_triggers <> 4 OR v_erreurs <> 0 THEN
        RAISE_APPLICATION_ERROR(-20972, 'Installation incomplete : '
            || v_objets || '/7 objets valides, ' || v_triggers
            || '/4 triggers actifs, ' || v_erreurs || ' erreur(s) de compilation');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : 7 objets C1-C2 valides, 4 triggers actifs, 0 erreur de compilation.');
END;
/
