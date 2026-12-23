/*
 * c4_preparer.sql <scenario> - remet le jeu synthetique a l'etat initial.
 * Scenario "avant" : desactive les deux triggers metier de COMMANDE, dans le
 * compte jetable COOP_C4 uniquement. Les autres scenarios les activent.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_etat VARCHAR2(10) := CASE '&1' WHEN 'avant' THEN 'DISABLE' ELSE 'ENABLE' END;
BEGIN
    IF USER <> 'COOP_C4' THEN
        RAISE_APPLICATION_ERROR(-20947, 'A lancer dans le compte jetable COOP_C4 seulement');
    END IF;
    C4_OUTILS.nettoyer;
    C4_OUTILS.vider_points;
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_CMD_R08 ' || v_etat;
    EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_CMD_CAPACITE ' || v_etat;
    DBMS_OUTPUT.PUT_LINE('Scenario &1 : TRG_CMD_R08 et TRG_CMD_CAPACITE ' || v_etat || 'D');
END;
/
EXIT
