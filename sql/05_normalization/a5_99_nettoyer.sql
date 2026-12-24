/*
 * a5_99_nettoyer.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : retire les objets crees par les scripts a5_01, a5_04, a5_05 et a5_06, et eux seuls,
 * par leur nom exact. Aucune table du projet n'est touchee. Un objet absent est ignore.
 *   @a5_99_nettoyer.sql <SCHEMA>      le schema est demande pour eviter une erreur
 */
SET SERVEROUTPUT ON FORMAT WRAPPED VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    TYPE t_noms IS TABLE OF VARCHAR2(30);
    v_noms t_noms := t_noms('V_A5_RECONSTRUITE', 'A5_COMMANDE', 'A5_GROUPE', 'A5_PANIER', 'A5_CLIENT_SOURCE', 'A5_PERSONNE', 'A5_SITE',
        'A5_COMPL_GROUPE', 'A5_COMPL_PANIER', 'A5_COMPL_CLIENT_SOURCE', 'A5_COMPL_PERSONNE', 'A5_COMPL_SITE',
        'A5_PLAT', 'V_A5_COMMANDE_PLATE');
    v_type VARCHAR2(30);
    v_nb NUMBER := 0;
BEGIN
    IF USER <> UPPER('&1') THEN
        RAISE_APPLICATION_ERROR(-20501, 'Schema connecte : ' || USER || ', different du schema annonce');
    END IF;
    FOR i IN 1 .. v_noms.COUNT LOOP
        SELECT MAX(object_type) INTO v_type FROM USER_OBJECTS WHERE object_name = v_noms(i) AND object_type IN ('TABLE', 'VIEW');
        IF v_type IS NOT NULL THEN
            EXECUTE IMMEDIATE 'DROP ' || v_type || ' ' || v_noms(i) || CASE v_type WHEN 'TABLE' THEN ' PURGE' END;
            v_nb := v_nb + 1;
        END IF;
    END LOOP;
    SELECT COUNT(*) INTO v_type FROM USER_OBJECTS WHERE object_name LIKE 'A5\_%' ESCAPE '\' OR object_name LIKE 'V\_A5\_%' ESCAPE '\';
    DBMS_OUTPUT.PUT_LINE('A5 : ' || v_nb || ' objets retires, ' || v_type || ' restant(s)');
END;
/
