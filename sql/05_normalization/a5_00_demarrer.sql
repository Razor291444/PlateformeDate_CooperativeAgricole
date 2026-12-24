/*
 * a5_00_demarrer.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : premiere etape. Refuse de commencer si un nom necessaire est deja pris, puis
 * cree le registre A5_REGISTRE, ou chaque objet cree par cette execution est inscrit.
 *
 *   @a5_00_demarrer.sql <SCHEMA> <JETON>
 *
 * JETON : 32 caracteres hexadecimaux tires au hasard par executer_a5.sh et gardes hors
 * de la base. Il est ecrit dans le registre par le CREATE TABLE ... AS SELECT lui-meme :
 * un registre qui ne contient pas ce jeton n'est pas celui de cette execution.
 *
 * Ce controle ne reserve pas les noms : un objet cree par quelqu'un d'autre juste apres
 * fait echouer le CREATE suivant (ORA-00955), qui n'ecrase rien.
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    TYPE t_noms IS TABLE OF VARCHAR2(128);
    -- Tables, vues, puis contraintes (et leurs index) de toute la demonstration
    v_noms t_noms := t_noms('A5_REGISTRE', 'V_A5_COMMANDE_PLATE', 'V_A5_RECONSTRUITE', 'A5_PLAT',
        'A5_COMPL_SITE', 'A5_COMPL_PERSONNE', 'A5_COMPL_CLIENT_SOURCE', 'A5_COMPL_PANIER', 'A5_COMPL_GROUPE',
        'A5_SITE', 'A5_PERSONNE', 'A5_CLIENT_SOURCE', 'A5_PANIER', 'A5_GROUPE', 'A5_COMMANDE',
        'A5_BCNF_COURRIEL', 'A5_BCNF_CLIENT', 'A5_BCNF_SANS_COURRIEL', 'V_A5_BCNF_RECONSTRUITE',
        'A5_PK_SITE', 'A5_PK_PERSONNE', 'A5_UQ_COURRIEL', 'A5_PK_CLIENT', 'A5_FK_CS_SITE', 'A5_FK_CS_PERSONNE',
        'A5_PK_PANIER', 'A5_FK_PANIER_SITE', 'A5_PK_GROUPE', 'A5_PK_COMMANDE', 'A5_FK_CMD_CLIENT', 'A5_FK_CMD_PANIER', 'A5_FK_CMD_GROUPE',
        'A5_PK_BCNF_COURRIEL', 'A5_FK_BCNF_PERSONNE', 'A5_PK_BCNF_CLIENT', 'A5_FK_BCNF_COURRIEL', 'A5_PK_BCNF_SANS', 'A5_FK_BCNF_SANS_CLIENT', 'A5_FK_BCNF_SANS_PERS');
    v_nb NUMBER := 0;
BEGIN
    IF USER <> UPPER('&1') THEN
        RAISE_APPLICATION_ERROR(-20510, 'Schema connecte : ' || USER || ', different du schema annonce');
    END IF;
    IF NOT REGEXP_LIKE('&2', '^[0-9a-f]{32}$') THEN RAISE_APPLICATION_ERROR(-20510, 'Jeton invalide'); END IF;
    FOR i IN 1 .. v_noms.COUNT LOOP
        FOR o IN (SELECT object_type AS type, 'OBJECT_ID ' || object_id AS detail FROM USER_OBJECTS WHERE object_name = v_noms(i)
                  UNION ALL SELECT 'CONTRAINTE', 'table ' || table_name FROM USER_CONSTRAINTS WHERE constraint_name = v_noms(i)) LOOP
            DBMS_OUTPUT.PUT_LINE('DEJA PRIS  ' || RPAD(v_noms(i), 26) || RPAD(o.type, 12) || o.detail);
            v_nb := v_nb + 1;
        END LOOP;
    END LOOP;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20511, 'REFUS : ' || v_nb || ' nom(s) deja pris. Rien n''est cree, modifie ni supprime');
    END IF;
END;
/
CREATE TABLE A5_REGISTRE AS
SELECT '&2' AS jeton, 0 AS ordre, CAST('A5_REGISTRE' AS VARCHAR2(128)) AS nom, CAST('TABLE' AS VARCHAR2(30)) AS type,
       CAST(NULL AS NUMBER) AS object_id, CAST(NULL AS DATE) AS cree_le, CAST(NULL AS VARCHAR2(64)) AS empreinte_vue
  FROM DUAL;
-- Le CREATE est deja valide : cette inscription est une seconde transaction.
UPDATE A5_REGISTRE r
   SET (object_id, cree_le) = (SELECT o.object_id, o.created FROM USER_OBJECTS o WHERE o.object_name = 'A5_REGISTRE' AND o.object_type = 'TABLE')
 WHERE r.nom = 'A5_REGISTRE' AND r.jeton = '&2';
COMMIT;
DECLARE
    v_id NUMBER;
BEGIN
    SELECT object_id INTO v_id FROM A5_REGISTRE WHERE nom = 'A5_REGISTRE' AND jeton = '&2';
    DBMS_OUTPUT.PUT_LINE('Aucun nom deja pris. Registre A5_REGISTRE cree, OBJECT_ID ' || v_id);
END;
/
