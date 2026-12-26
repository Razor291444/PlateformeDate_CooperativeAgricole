-- c7_vues.sql - contenu exact des vues C6 accessibles au compte connecte. Compare
-- avant et apres l'activation : C7 ne doit rien changer a l'usage normal.
SET SERVEROUTPUT ON SIZE UNLIMITED FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_colonnes VARCHAR2(4000);
    v_resume   VARCHAR2(200);
BEGIN
    FOR v IN (SELECT view_name FROM ALL_VIEWS WHERE owner = 'COOP_C7' ORDER BY view_name) LOOP
        SELECT LISTAGG(column_name, ' || ''|'' || ') WITHIN GROUP (ORDER BY column_id) INTO v_colonnes
          FROM ALL_TAB_COLUMNS WHERE owner = 'COOP_C7' AND table_name = v.view_name;
        EXECUTE IMMEDIATE 'SELECT COUNT(*) || '' ligne(s), empreinte '' || NVL(SUM(ORA_HASH(' || v_colonnes || ')), 0) FROM COOP_C7.'
            || v.view_name INTO v_resume;
        DBMS_OUTPUT.PUT_LINE(RPAD(v.view_name, 24) || v_resume);
    END LOOP;
END;
/
EXIT
