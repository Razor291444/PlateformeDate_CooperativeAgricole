/*
 * a5_98_controler.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : verifie que chaque objet inscrit est toujours celui de cette execution. Lecture
 * seule. Lance avant de charger des donnees et avant les tests.
 *   @a5_98_controler.sql <JETON>
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_nb NUMBER; v_ok NUMBER;
BEGIN
    SELECT COUNT(*), COUNT(CASE WHEN r.jeton = '&1' AND o.object_id = r.object_id AND o.created = r.cree_le
                             AND (r.type <> 'VIEW' OR r.empreinte_vue = (SELECT STANDARD_HASH(v.text_vc, 'SHA256') FROM USER_VIEWS v WHERE v.view_name = r.nom))
                            THEN 1 END)
      INTO v_nb, v_ok
      FROM A5_REGISTRE r LEFT JOIN USER_OBJECTS o ON o.object_name = r.nom AND o.object_type = r.type;
    IF v_nb = 0 OR v_nb <> v_ok THEN
        RAISE_APPLICATION_ERROR(-20512, 'REFUS : ' || (v_nb - v_ok) || ' objet(s) inscrit(s) absent(s), remplace(s) ou sans preuve');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Propriete verifiee : ' || v_ok || ' objets, registre compris');
END;
/
