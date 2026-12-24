/*
 * a5_99_nettoyer.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : retire les objets crees par UNE execution, celle du JETON, d'apres A5_REGISTRE.
 *   @a5_99_nettoyer.sql <SCHEMA> <JETON>
 *
 * Un nom, ou le prefixe A5_, ne prouve rien. Un objet est supprime seulement si son
 * type, son OBJECT_ID et sa date de creation sont ceux inscrits juste apres sa creation
 * et, pour une vue, si son texte n'a pas change. L'OBJECT_ID seul ne suffit pas pour une
 * vue : CREATE OR REPLACE le garde, et Oracle peut le redonner apres DROP puis CREATE.
 *
 *   RETIRE     identite verifiee
 *   ABSENT     deja supprime par quelqu'un d'autre
 *   CONSERVE   un autre objet porte ce nom : il n'appartient pas a l'essai
 *   INCERTAIN  origine non prouvee : rien n'est supprime, le registre reste, code d'erreur
 *
 * Limites : la date est a la seconde pres ; la verification et le DROP qui suit ne sont
 * pas atomiques. Reserver le schema d'essai a un seul travail a la fois.
 */
SET LINESIZE 170 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_nb NUMBER; v_id NUMBER; v_cree DATE; v_type VARCHAR2(30); v_vue VARCHAR2(64); v_autre VARCHAR2(128);
    v_retires NUMBER := 0; v_conserves NUMBER := 0; v_incertains NUMBER := 0;
    PROCEDURE dire(p_etat VARCHAR2, p_nom VARCHAR2, p_texte VARCHAR2) IS
    BEGIN DBMS_OUTPUT.PUT_LINE('  ' || RPAD(p_etat, 11) || RPAD(p_nom, 24) || p_texte); END;
    PROCEDURE clore(p_nom VARCHAR2) IS
    BEGIN EXECUTE IMMEDIATE 'DELETE FROM A5_REGISTRE WHERE nom = :1 AND jeton = :2' USING p_nom, '&2'; COMMIT; END;
    PROCEDURE lire(p_nom VARCHAR2) IS      -- table ou vue de ce nom, aujourd'hui
    BEGIN
        SELECT MAX(object_id), MAX(created), MAX(object_type) INTO v_id, v_cree, v_type
          FROM USER_OBJECTS WHERE object_name = p_nom AND object_type NOT IN ('INDEX', 'TRIGGER');
        SELECT MAX(STANDARD_HASH(text_vc, 'SHA256')) INTO v_vue FROM USER_VIEWS WHERE view_name = p_nom;
    END;
    PROCEDURE registre_valide IS
        v_jeton NUMBER;
    BEGIN
        lire('A5_REGISTRE');
        IF v_id IS NULL THEN RAISE_APPLICATION_ERROR(-20514, 'REFUS : pas de registre A5_REGISTRE, donc aucune preuve. Rien n''est supprime'); END IF;
        BEGIN
            EXECUTE IMMEDIATE q'[SELECT COUNT(*) FROM A5_REGISTRE WHERE nom = 'A5_REGISTRE' AND type = :1 AND jeton = :2 AND object_id = :3 AND cree_le = :4]'
               INTO v_jeton USING v_type, '&2', v_id, v_cree;
        EXCEPTION WHEN OTHERS THEN v_jeton := 0;      -- autre structure : ce n'est pas le notre
        END;
        IF v_jeton <> 1 THEN RAISE_APPLICATION_ERROR(-20514, 'REFUS : A5_REGISTRE n''est pas le registre de cette execution. Rien n''est supprime'); END IF;
    END;
BEGIN
    IF USER <> UPPER('&1') THEN RAISE_APPLICATION_ERROR(-20510, 'Schema connecte : ' || USER || ', different du schema annonce'); END IF;
    registre_valide;
    DECLARE
        TYPE t_ligne IS RECORD (nom VARCHAR2(128), type VARCHAR2(30), object_id NUMBER, cree_le DATE, empreinte_vue VARCHAR2(64));
        TYPE t_lignes IS TABLE OF t_ligne;
        l t_lignes;
    BEGIN      -- l'ordre inverse retire les tables referencees apres celles qui les referencent
        EXECUTE IMMEDIATE q'[SELECT nom, type, object_id, cree_le, empreinte_vue FROM A5_REGISTRE WHERE jeton = :1 AND nom <> 'A5_REGISTRE' ORDER BY ordre DESC]'
           BULK COLLECT INTO l USING '&2';
        FOR i IN 1 .. l.COUNT LOOP
            lire(l(i).nom);
            IF l(i).object_id IS NULL THEN
                IF v_id IS NULL THEN
                    dire('ABSENT', l(i).nom, 'annonce ; aucun objet a ce nom aujourd''hui'); clore(l(i).nom);
                ELSE
                    dire('INCERTAIN', l(i).nom, 'creation annoncee mais non inscrite ; ' || v_type || ' ' || v_id || ' conserve'); v_incertains := v_incertains + 1;
                END IF;
            ELSIF v_id = l(i).object_id AND v_type = l(i).type AND v_cree = l(i).cree_le
                  AND (v_type <> 'VIEW' OR v_vue = l(i).empreinte_vue) THEN
                BEGIN
                    EXECUTE IMMEDIATE 'DROP ' || v_type || ' "' || l(i).nom || '"' || CASE v_type WHEN 'TABLE' THEN ' PURGE' END;
                    dire('RETIRE', l(i).nom, v_type || ' ' || v_id); clore(l(i).nom); v_retires := v_retires + 1;
                EXCEPTION WHEN OTHERS THEN      -- par exemple une cle etrangere d'un autre travail
                    dire('INCERTAIN', l(i).nom, 'suppression refusee par Oracle : ' || SUBSTR(SQLERRM, 1, 100)); v_incertains := v_incertains + 1;
                END;
            ELSE
                SELECT MAX(object_name) INTO v_autre FROM USER_OBJECTS WHERE object_id = l(i).object_id AND object_name <> l(i).nom;
                IF v_autre IS NOT NULL THEN
                    dire('INCERTAIN', l(i).nom, 'l''objet de l''essai a ete renomme ' || v_autre || ' ; conserve'); v_incertains := v_incertains + 1;
                ELSIF v_id IS NULL THEN
                    dire('ABSENT', l(i).nom, 'deja supprime'); clore(l(i).nom);
                ELSE
                    dire('CONSERVE', l(i).nom, 'remplace : inscrit ' || l(i).type || ' ' || l(i).object_id || ', trouve ' || v_type || ' ' || v_id
                        || CASE WHEN v_id = l(i).object_id THEN CASE WHEN v_cree <> l(i).cree_le THEN ', recree le ' || TO_CHAR(v_cree, 'DD/MM HH24:MI:SS') ELSE ', texte different' END END);
                    clore(l(i).nom); v_conserves := v_conserves + 1;
                END IF;
            END IF;
        END LOOP;
    END;
    IF v_incertains > 0 THEN
        DBMS_OUTPUT.PUT_LINE('A5 : ' || v_retires || ' objets retires, ' || v_conserves || ' conserve(s), ' || v_incertains || ' incertain(s). Registre garde.');
        DBMS_OUTPUT.PUT_LINE('  Un responsable du schema doit examiner chaque objet incertain, le supprimer ou le renommer');
        DBMS_OUTPUT.PUT_LINE('  lui-meme, puis relancer ce nettoyage.');
        RAISE_APPLICATION_ERROR(-20515, 'REFUS : propriete non prouvee pour ' || v_incertains || ' objet(s)');
    END IF;
    registre_valide;      -- de nouveau, juste avant de le supprimer
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM A5_REGISTRE' INTO v_nb;
    IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20515, 'REFUS : le registre contient des lignes d''une autre origine. Il est garde'); END IF;
    EXECUTE IMMEDIATE 'DROP TABLE A5_REGISTRE PURGE';
    DBMS_OUTPUT.PUT_LINE('A5 : ' || v_retires || ' objets retires, ' || v_conserves || ' conserve(s), 0 incertain. Registre retire.');
END;
/
