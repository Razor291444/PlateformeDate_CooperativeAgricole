/*
 * a6_echec_actualisation_test.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : que reste-t-il dans MV_CA_SITE_MOIS quand son actualisation echoue ?
 *
 *   @a6_echec_actualisation_test.sql <SCHEMA>
 *
 * A LANCER SEULEMENT DANS UN SCHEMA D'ESSAI SANS AUTRE UTILISATEUR : la colonne
 * SITE.nom est renommee quelques instants pour provoquer un vrai echec, puis
 * retablie, y compris apres une erreur. Aucune ligne n'est modifiee. Les vues qui
 * lisent SITE.nom (C6) deviennent invalides : le test recompile celles-la, et elles
 * seules. Si la session est tuee pendant le test :
 *   ALTER TABLE SITE RENAME COLUMN nom_essai_a6 TO nom;
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT
PROMPT === A6, echec d'une actualisation ===
DECLARE
    v_avant VARCHAR2(200); v_apres VARCHAR2(200);
    v_renomme BOOLEAN := FALSE;
    v_echec BOOLEAN := FALSE;
    v_etat VARCHAR2(60);
    v_erreur VARCHAR2(2000);
    TYPE t_noms IS TABLE OF VARCHAR2(128);
    v_vues t_noms;      -- vues valides avant le test
    v_nb NUMBER;

    FUNCTION contenu RETURN VARCHAR2 IS
        n NUMBER; m NUMBER; h NUMBER;
    BEGIN
        SELECT COUNT(*), SUM(ca_mensuel), SUM(ORA_HASH(mois || '|' || site || '|' || ca_mensuel || '|' || nb_commandes))
          INTO n, m, h FROM MV_CA_SITE_MOIS;
        RETURN n || ' lignes, montant ' || m || ', empreinte ' || h;
    END;
    PROCEDURE retablir IS
    BEGIN
        IF v_renomme THEN
            EXECUTE IMMEDIATE 'ALTER TABLE SITE RENAME COLUMN nom_essai_a6 TO nom';
            v_renomme := FALSE;
            FOR i IN 1 .. v_vues.COUNT LOOP
                SELECT COUNT(*) INTO v_nb FROM USER_OBJECTS
                 WHERE object_type = 'VIEW' AND object_name = v_vues(i) AND status = 'INVALID';
                IF v_nb = 1 THEN
                    EXECUTE IMMEDIATE 'ALTER VIEW "' || v_vues(i) || '" COMPILE';
                    DBMS_OUTPUT.PUT_LINE('Recompilee : ' || v_vues(i));
                END IF;
            END LOOP;
        END IF;
    END;
BEGIN
    IF USER <> UPPER('&1') THEN
        RAISE_APPLICATION_ERROR(-20611, 'Schema connecte : ' || USER || ', different du schema annonce');
    END IF;
    SELECT object_name BULK COLLECT INTO v_vues
      FROM USER_OBJECTS WHERE object_type = 'VIEW' AND status = 'VALID';
    v_avant := contenu;
    DBMS_OUTPUT.PUT_LINE('Avant   : ' || v_avant);

    EXECUTE IMMEDIATE 'ALTER TABLE SITE RENAME COLUMN nom TO nom_essai_a6';
    v_renomme := TRUE;
    BEGIN
        DBMS_MVIEW.REFRESH(list => 'MV_CA_SITE_MOIS', method => 'C', atomic_refresh => TRUE);
    EXCEPTION
        WHEN OTHERS THEN
            v_echec := TRUE;
            DBMS_OUTPUT.PUT_LINE('Echec provoque : ' || SUBSTR(SQLERRM, 1, 300));
    END;
    v_apres := contenu;
    SELECT staleness INTO v_etat FROM USER_MVIEWS WHERE mview_name = 'MV_CA_SITE_MOIS';
    DBMS_OUTPUT.PUT_LINE('Apres   : ' || v_apres || ' (etat Oracle : ' || v_etat || ')');
    retablir;
    IF NOT v_echec THEN RAISE_APPLICATION_ERROR(-20614, 'ECART : l''actualisation aurait du echouer'); END IF;
    IF v_apres <> v_avant THEN RAISE_APPLICATION_ERROR(-20614, 'ECART : le contenu a change'); END IF;

    DBMS_MVIEW.REFRESH(list => 'MV_CA_SITE_MOIS', method => 'C', atomic_refresh => TRUE);
    IF contenu <> v_avant THEN RAISE_APPLICATION_ERROR(-20614, 'ECART apres la reprise'); END IF;
    DBMS_OUTPUT.PUT_LINE('Reprise : actualisation reussie, meme contenu');
    FOR i IN 1 .. v_vues.COUNT LOOP
        SELECT COUNT(*) INTO v_nb FROM USER_OBJECTS
         WHERE object_type = 'VIEW' AND object_name = v_vues(i) AND status = 'VALID';
        IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20614, 'ECART : vue invalide ' || v_vues(i)); END IF;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('A6 ECHEC D''ACTUALISATION : ANCIENS CHIFFRES CONSERVES');
EXCEPTION
    WHEN OTHERS THEN
        v_erreur := SQLERRM;
        retablir;
        RAISE_APPLICATION_ERROR(-20615, v_erreur);
END;
/
WHENEVER SQLERROR CONTINUE
SET FEEDBACK ON
