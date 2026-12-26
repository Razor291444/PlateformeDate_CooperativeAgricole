/*
 * 07_verifier_c3.sql - controle que TRG_CMD_CAPACITE est la version C3, valide
 * et active, et que les autres protections le sont toujours.
 */
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT === Verification de l'installation C3 ===
DECLARE
    v_version  NUMBER;
    v_triggers NUMBER;
    v_invalides NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_version
      FROM USER_SOURCE
     WHERE name = 'TRG_CMD_CAPACITE' AND type = 'TRIGGER'
       AND text LIKE '%Regle C3 :%';
    SELECT COUNT(*) INTO v_triggers
      FROM USER_TRIGGERS t
      JOIN USER_OBJECTS o
        ON o.object_name = t.trigger_name AND o.object_type = 'TRIGGER'
     WHERE t.trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE',
                              'TRG_PANIER_GARDE', 'TRG_CMD_AUDIT')
       AND t.status = 'ENABLED' AND o.status = 'VALID';
    -- Une vue materialisee (L5) devient "a recompiler" a chaque ecriture dans COMMANDE :
    -- elle est ancienne, pas en erreur.
    SELECT COUNT(*) INTO v_invalides FROM USER_OBJECTS WHERE status <> 'VALID' AND object_type <> 'MATERIALIZED VIEW';

    IF v_version <> 1 OR v_triggers <> 4 OR v_invalides <> 0 THEN
        RAISE_APPLICATION_ERROR(-20963, 'C3 non conforme : version C3 ' || v_version
            || '/1, triggers actifs et valides ' || v_triggers
            || '/4, objets invalides du schema ' || v_invalides);
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : TRG_CMD_CAPACITE en version C3, 4 triggers actifs, aucun objet invalide.');
END;
/
