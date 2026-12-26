/*
 * prerequis.sql <proprietaire> <prefixe des roles> <comptes metier separes par des virgules>
 * ADMINISTRATEUR, lecture seule : la base est-elle prete pour une installation neuve ?
 */
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_texte VARCHAR2(400);
    v_nb    NUMBER;
BEGIN
    SELECT MAX(banner) INTO v_texte FROM V$VERSION WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE('Version : ' || v_texte);
    IF DBMS_DB_VERSION.VERSION < 23 THEN
        RAISE_APPLICATION_ERROR(-20900, 'Oracle 26ai du kit attendu. Sur 11g, C7 n''existe pas : voir docs/fiabilite');
    END IF;
    SELECT MAX(value) INTO v_texte FROM V$OPTION WHERE parameter = 'Fine-grained access control';
    IF NVL(v_texte, 'FALSE') <> 'TRUE' THEN
        RAISE_APPLICATION_ERROR(-20901, 'Securite par ligne indisponible : C7 ne peut pas etre installee');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Securite par ligne : disponible');

    SELECT COUNT(*) INTO v_nb FROM DBA_USERS WHERE username = '&1' AND account_status = 'OPEN';
    IF v_nb = 0 THEN
        RAISE_APPLICATION_ERROR(-20902, 'Proprietaire &1 absent ou verrouille');
    END IF;
    SELECT COUNT(*) INTO v_nb FROM DBA_OBJECTS WHERE owner = '&1';
    DBMS_OUTPUT.PUT_LINE('Objets dans le schema &1 : ' || v_nb);
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20903, 'Le schema &1 contient deja ' || v_nb
            || ' objet(s) : installation refusee, rien n''est modifie');
    END IF;
    SELECT LISTAGG(name, ', ') WITHIN GROUP (ORDER BY name) INTO v_texte FROM SYS.USER$
     WHERE name LIKE '&2\_%' ESCAPE '\' OR INSTR(',&3,', ',' || name || ',') > 0;
    IF v_texte IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20904, 'Roles ou comptes deja pris : ' || v_texte || '. Rien n''est modifie');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Roles &2._* et comptes metier : aucun');
END;
/
EXIT
