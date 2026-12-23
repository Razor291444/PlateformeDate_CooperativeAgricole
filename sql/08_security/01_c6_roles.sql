/*
 * 01_c6_roles.sql <prefixe>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : cree les quatre roles du projet. A lancer par un ADMINISTRATEUR.
 *   projet : @01_c6_roles.sql ROLE_COOP
 *
 * Un role est global a la base. Si un role ou un compte porte deja un de ces
 * noms, le script s'arrete avant toute creation : il ne remplace rien.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    TYPE t_noms IS TABLE OF VARCHAR2(30);
    v_roles t_noms := t_noms('&1._ANALYSTE', '&1._AGENT_SITE', '&1._OPERATEUR', '&1._AUDITEUR');
    v_nb    NUMBER;
BEGIN
    FOR i IN 1 .. v_roles.COUNT LOOP
        SELECT (SELECT COUNT(*) FROM DBA_ROLES WHERE role = v_roles(i))
             + (SELECT COUNT(*) FROM DBA_USERS WHERE username = v_roles(i)) INTO v_nb FROM DUAL;
        IF v_nb > 0 THEN
            RAISE_APPLICATION_ERROR(-20950, 'Le nom ' || v_roles(i) || ' est deja pris : aucun role cree');
        END IF;
    END LOOP;
    FOR i IN 1 .. v_roles.COUNT LOOP
        EXECUTE IMMEDIATE 'CREATE ROLE ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_roles(i));
        -- Seul privilege systeme accorde.
        EXECUTE IMMEDIATE 'GRANT CREATE SESSION TO ' || v_roles(i);
        -- Oracle donne chaque role a son createur, avec ADMIN OPTION : inutile ici.
        EXECUTE IMMEDIATE 'REVOKE ' || v_roles(i) || ' FROM ' || USER;
        DBMS_OUTPUT.PUT_LINE('Cree : ' || v_roles(i));
    END LOOP;
END;
/
