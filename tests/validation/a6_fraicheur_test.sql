/*
 * a6_fraicheur_test.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : MV_CA_SITE_MOIS reste ancienne tant qu'elle n'est pas actualisee.
 *
 *   @a6_fraicheur_test.sql <SCHEMA>
 *
 * A LANCER SEULEMENT DANS UN SCHEMA D'ESSAI : le nom du schema est demande pour
 * eviter une erreur de connexion. MV_CA_SITE_MOIS doit exister (02_a6_creer_vue.sql).
 *
 * Le test VALIDE ses donnees : DBMS_MVIEW.REFRESH fait un COMMIT, un ROLLBACK final
 * ne suffirait donc pas. Il cree une personne, un client, un panier et une commande,
 * puis supprime ces lignes-la par leur identifiant exact, y compris apres une erreur.
 * Les lignes d'audit de cette seule commande sont retirees si le journal C1 existe.
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT
PROMPT === A6, test de fraicheur ===
DECLARE
    c_commande CONSTANT NUMBER := 9600000000001;
    c_panier   CONSTANT NUMBER := 9600000000001;
    c_client   CONSTANT NUMBER := 9600000000001;
    c_montant  CONSTANT NUMBER := 1000;
    v_personne NUMBER;
    v_site     SITE.id_site%TYPE;
    v_nom      SITE.nom%TYPE;
    v_cree     BOOLEAN := FALSE;
    v_audit    NUMBER;
    v_nb       NUMBER;
    v_avant    VARCHAR2(400);
    v_ca0 NUMBER; v_ca1 NUMBER; v_mv0 NUMBER; v_mv1 NUMBER;
    v_erreur   VARCHAR2(2000);

    PROCEDURE exiger(p_ok BOOLEAN, p_texte VARCHAR2) IS
    BEGIN
        IF p_ok THEN DBMS_OUTPUT.PUT_LINE('  OK    ' || p_texte);
        ELSE RAISE_APPLICATION_ERROR(-20610, 'ECART : ' || p_texte); END IF;
    END;

    FUNCTION differences RETURN NUMBER IS
        v NUMBER;
    BEGIN
        WITH direct AS (
            SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois, s.nom AS site,
                   SUM(cmd.montant) AS ca_mensuel, COUNT(*) AS nb_commandes
              FROM COMMANDE cmd
              JOIN PANIER p ON p.id_panier = cmd.id_panier
              JOIN SITE s   ON s.id_site   = p.id_site
             WHERE cmd.statut = 'CONFIRMEE'
             GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom
        ), vue AS (SELECT mois, site, ca_mensuel, nb_commandes FROM MV_CA_SITE_MOIS)
        SELECT (SELECT COUNT(*) FROM (SELECT * FROM direct MINUS SELECT * FROM vue))
             + (SELECT COUNT(*) FROM (SELECT * FROM vue MINUS SELECT * FROM direct))
          INTO v FROM DUAL;
        RETURN v;
    END;

    FUNCTION ca_direct RETURN NUMBER IS
        v NUMBER;
    BEGIN
        SELECT SUM(cmd.montant) INTO v
          FROM COMMANDE cmd JOIN PANIER p ON p.id_panier = cmd.id_panier
         WHERE cmd.statut = 'CONFIRMEE' AND p.id_site = v_site
           AND TO_CHAR(cmd.date_commande, 'YYYY-MM') = '2026-12';
        RETURN v;
    END;

    FUNCTION ca_vue RETURN NUMBER IS
        v NUMBER;
    BEGIN
        SELECT SUM(ca_mensuel) INTO v FROM MV_CA_SITE_MOIS WHERE mois = '2026-12' AND site = v_nom;
        RETURN v;
    END;

    -- Etat des donnees du projet : nombre et empreinte des lignes, paniers sur-reserves.
    FUNCTION empreinte RETURN VARCHAR2 IS
        v VARCHAR2(400); n NUMBER; h NUMBER;
    BEGIN
        SELECT COUNT(*), SUM(ORA_HASH(id_commande || '|' || id_client_source || '|' || id_panier || '|'
               || id_groupe || '|' || TO_CHAR(date_commande, 'YYYYMMDDHH24MISSFF') || '|'
               || nb_places || '|' || montant || '|' || statut)) INTO n, h FROM COMMANDE;
        v := 'commandes ' || n || '/' || h;
        SELECT COUNT(*), SUM(ORA_HASH(id_panier || '|' || id_site || '|' || libelle || '|' || capacite
               || '|' || TO_CHAR(debut, 'YYYYMMDDHH24MISSFF'))) INTO n, h FROM PANIER;
        v := v || ', paniers ' || n || '/' || h;
        SELECT COUNT(*) INTO n FROM CLIENT_SOURCE; v := v || ', clients ' || n;
        SELECT COUNT(*) INTO n FROM PERSONNE;      v := v || ', personnes ' || n;
        SELECT COUNT(*) INTO n FROM (
            SELECT p.id_panier FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
             WHERE c.statut = 'CONFIRMEE' GROUP BY p.id_panier, p.capacite
            HAVING SUM(c.nb_places) > p.capacite);
        v := v || ', paniers sur-reserves ' || n;
        IF v_audit = 1 THEN
            EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM AUDIT_COMMANDE' INTO n; v := v || ', audit ' || n;
        END IF;
        RETURN v;
    END;

    PROCEDURE nettoyer IS
    BEGIN
        IF NOT v_cree THEN RETURN; END IF;
        DELETE FROM COMMANDE WHERE id_commande = c_commande AND id_panier = c_panier AND id_client_source = c_client;
        IF v_audit = 1 THEN
            EXECUTE IMMEDIATE 'DELETE FROM AUDIT_COMMANDE WHERE id_commande = :1' USING c_commande;
        END IF;
        DELETE FROM PANIER WHERE id_panier = c_panier AND libelle = 'TEST_A6 fraicheur';
        DELETE FROM CLIENT_SOURCE WHERE id_client_source = c_client AND nom_source = 'TEST_A6 client';
        DELETE FROM PERSONNE WHERE id_personne = v_personne;
        COMMIT;
        v_cree := FALSE;
    END;

    PROCEDURE actualiser IS
    BEGIN
        DBMS_MVIEW.REFRESH(list => 'MV_CA_SITE_MOIS', method => 'C', atomic_refresh => TRUE);
    END;
BEGIN
    IF USER <> UPPER('&1') THEN
        RAISE_APPLICATION_ERROR(-20611, 'Schema connecte : ' || USER || ', different du schema annonce');
    END IF;
    SELECT COUNT(*) INTO v_audit FROM USER_TABLES WHERE table_name = 'AUDIT_COMMANDE';
    SELECT (SELECT COUNT(*) FROM COMMANDE WHERE id_commande = c_commande)
         + (SELECT COUNT(*) FROM PANIER WHERE id_panier = c_panier)
         + (SELECT COUNT(*) FROM CLIENT_SOURCE WHERE id_client_source = c_client)
      INTO v_nb FROM DUAL;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20612, 'Identifiants d''essai deja utilises : rien n''est modifie');
    END IF;
    IF v_audit = 1 THEN
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE id_commande = :1' INTO v_nb USING c_commande;
        IF v_nb > 0 THEN RAISE_APPLICATION_ERROR(-20612, 'Traces d''audit existantes pour l''identifiant d''essai'); END IF;
    END IF;
    SELECT id_site, nom INTO v_site, v_nom FROM SITE WHERE nom = 'Site Angers';

    DBMS_OUTPUT.PUT_LINE('A. Apres une actualisation');
    actualiser;
    v_avant := empreinte;
    exiger(differences = 0, 'vue et calcul direct identiques');
    v_ca0 := ca_direct; v_mv0 := ca_vue;
    DBMS_OUTPUT.PUT_LINE('        ' || v_nom || ', 2026-12 : direct ' || v_ca0 || ', vue ' || v_mv0);

    DBMS_OUTPUT.PUT_LINE('B. Nouvelle commande d''essai de ' || c_montant || ', validee, sans actualiser');
    INSERT INTO PERSONNE (courriel_normalise) VALUES (NULL) RETURNING id_personne INTO v_personne;
    INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
        VALUES (c_client, v_site, v_personne, 'TEST_A6 client');
    INSERT INTO PANIER (id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire)
        VALUES (c_panier, v_site, 'TEST_A6 fraicheur', 'TEST', TIMESTAMP '2026-12-20 10:00:00', 60, 5, c_montant);
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
        VALUES (c_commande, c_client, c_panier, TIMESTAMP '2026-12-10 10:00:00', 1, c_montant, 'CONFIRMEE');
    COMMIT;
    v_cree := TRUE;
    v_ca1 := ca_direct; v_mv1 := ca_vue;
    DBMS_OUTPUT.PUT_LINE('        ' || v_nom || ', 2026-12 : direct ' || v_ca1 || ', vue ' || v_mv1);
    exiger(v_ca1 = v_ca0 + c_montant, 'le calcul direct voit la commande');
    exiger(v_mv1 = v_mv0, 'la vue garde l''ancien montant');
    exiger(differences = 2, 'une ligne differe dans chaque sens (2 differences)');

    DBMS_OUTPUT.PUT_LINE('C. Actualisation');
    actualiser;
    v_mv1 := ca_vue;
    DBMS_OUTPUT.PUT_LINE('        ' || v_nom || ', 2026-12 : direct ' || ca_direct || ', vue ' || v_mv1);
    exiger(v_mv1 = v_mv0 + c_montant AND differences = 0, 'vue et calcul direct de nouveau identiques');

    DBMS_OUTPUT.PUT_LINE('D. Suppression des seules donnees d''essai');
    nettoyer;
    exiger(differences = 2, 'sans actualisation, la vue contient encore la commande supprimee');
    actualiser;
    exiger(differences = 0 AND ca_vue = v_mv0, 'apres actualisation, montant de depart retrouve');
    exiger(empreinte = v_avant, 'donnees du projet identiques a l''etat initial');
    DBMS_OUTPUT.PUT_LINE('        ' || v_avant);
    DBMS_OUTPUT.PUT_LINE('A6 FRAICHEUR : TOUS LES CONTROLES SONT PASSES');
EXCEPTION
    WHEN OTHERS THEN
        v_erreur := SQLERRM;
        ROLLBACK;
        IF v_cree THEN
            nettoyer;
            actualiser;
            DBMS_OUTPUT.PUT_LINE('Donnees d''essai retirees apres l''erreur');
        END IF;
        RAISE_APPLICATION_ERROR(-20613, v_erreur);
END;
/
WHENEVER SQLERROR CONTINUE
SET FEEDBACK ON
