/*
 * a5_reconstruction_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : 1. les six relations A5_*, jointes par V_A5_RECONSTRUITE (a5_06),
 *           redonnent exactement le fichier a plat ;
 *           2. avec les complements, elles redonnent les six tables du projet.
 * Lecture seule. MINUS ignore les doublons : les nombres de lignes et de cles
 * distinctes sont donc compares aussi.
 */
SET LINESIZE 160 PAGESIZE 100 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
COLUMN relation FORMAT A16
PROMPT
PROMPT === A5, 1. reconstruction du fichier a plat par jointure des six relations ===
SELECT (SELECT COUNT(*) FROM A5_PLAT) AS lignes_fichier,
       (SELECT COUNT(*) FROM V_A5_RECONSTRUITE) AS lignes_reconstruites,
       (SELECT COUNT(DISTINCT id_commande) FROM V_A5_RECONSTRUITE) AS cles_reconstruites,
       (SELECT COUNT(*) FROM (SELECT * FROM A5_PLAT MINUS SELECT * FROM V_A5_RECONSTRUITE)) AS fichier_moins_reconstruit,
       (SELECT COUNT(*) FROM (SELECT * FROM V_A5_RECONSTRUITE MINUS SELECT * FROM A5_PLAT)) AS reconstruit_moins_fichier
  FROM DUAL;
PROMPT
PROMPT Requete executee :
LIST

PROMPT
PROMPT === A5, 2. six tables du projet : ce qui manque sans les complements, puis avec ===
VARIABLE ecarts NUMBER
DECLARE
    v_total NUMBER := 0;
    PROCEDURE comparer(p_nom VARCHAR2, p_projet VARCHAR2, p_seul VARCHAR2, p_complet VARCHAR2) IS
        n NUMBER; s NUMBER; c NUMBER; a NUMBER; b NUMBER;
    BEGIN
        EXECUTE IMMEDIATE 'SELECT (SELECT COUNT(*) FROM (' || p_projet || ')), (SELECT COUNT(*) FROM (' || p_projet || ' MINUS ' || p_seul || ')),'
            || ' (SELECT COUNT(*) FROM (' || p_complet || ')), (SELECT COUNT(*) FROM (' || p_projet || ' MINUS (' || p_complet || '))),'
            || ' (SELECT COUNT(*) FROM ((' || p_complet || ') MINUS ' || p_projet || ')) FROM DUAL' INTO n, s, c, a, b;
        DBMS_OUTPUT.PUT_LINE('  ' || RPAD(p_nom, 15) || LPAD(n, 8) || LPAD(s, 18) || LPAD(c, 16) || LPAD(a, 18) || LPAD(b, 18));
        v_total := v_total + ABS(n - c) + a + b;
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE('  Table          Projet   Absentes du      Reconstruites   Projet MINUS      Reconstruit');
    DBMS_OUTPUT.PUT_LINE('                 (lignes) fichier a plat   avec complement reconstruit       MINUS projet');
    comparer('SITE', 'SELECT id_site, nom, ville, role FROM SITE', 'SELECT id_site, nom, ville, role FROM A5_SITE',
        'SELECT id_site, nom, ville, role FROM A5_SITE UNION ALL SELECT id_site, nom, ville, role FROM A5_COMPL_SITE');
    comparer('PERSONNE', 'SELECT id_personne, courriel_normalise, id_personne_parrain FROM PERSONNE',
        'SELECT id_personne, courriel_normalise, TO_NUMBER(NULL) FROM A5_PERSONNE',
        'SELECT id_personne, courriel_normalise, TO_NUMBER(NULL) AS parrain FROM A5_PERSONNE WHERE id_personne NOT IN (SELECT id_personne FROM A5_COMPL_PERSONNE)'
        || ' UNION ALL SELECT id_personne, courriel_normalise, id_personne_parrain FROM A5_COMPL_PERSONNE');
    comparer('CLIENT_SOURCE',
        'SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source FROM CLIENT_SOURCE',
        'SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source FROM A5_CLIENT_SOURCE',
        'SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source FROM A5_CLIENT_SOURCE'
        || ' UNION ALL SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source FROM A5_COMPL_CLIENT_SOURCE');
    comparer('PANIER', 'SELECT id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire FROM PANIER',
        'SELECT id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire FROM A5_PANIER',
        'SELECT id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire FROM A5_PANIER'
        || ' UNION ALL SELECT id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire FROM A5_COMPL_PANIER');
    comparer('GROUPE', 'SELECT id_groupe FROM GROUPE', 'SELECT id_groupe FROM A5_GROUPE',
        'SELECT id_groupe FROM A5_GROUPE UNION ALL SELECT id_groupe FROM A5_COMPL_GROUPE');
    comparer('COMMANDE', 'SELECT id_commande, id_client_source, id_panier, id_groupe, date_commande, nb_places, montant, statut FROM COMMANDE',
        'SELECT id_commande, id_client_source, id_panier, id_groupe, date_commande, nb_places, montant, statut FROM A5_COMMANDE',
        'SELECT id_commande, id_client_source, id_panier, id_groupe, date_commande, nb_places, montant, statut FROM A5_COMMANDE');
    :ecarts := v_total;
END;
/
DECLARE
    v_plat NUMBER; v_rec NUMBER; v_cles NUMBER; v_a NUMBER; v_b NUMBER; v_parrains NUMBER;
BEGIN
    SELECT COUNT(id_personne_parrain) INTO v_parrains FROM PERSONNE;
    DBMS_OUTPUT.PUT_LINE('  Parrainages dans PERSONNE (colonne absente du fichier a plat) : ' || v_parrains);
    SELECT (SELECT COUNT(*) FROM A5_PLAT), (SELECT COUNT(*) FROM V_A5_RECONSTRUITE), (SELECT COUNT(DISTINCT id_commande) FROM V_A5_RECONSTRUITE),
           (SELECT COUNT(*) FROM (SELECT * FROM A5_PLAT MINUS SELECT * FROM V_A5_RECONSTRUITE)),
           (SELECT COUNT(*) FROM (SELECT * FROM V_A5_RECONSTRUITE MINUS SELECT * FROM A5_PLAT))
      INTO v_plat, v_rec, v_cles, v_a, v_b FROM DUAL;
    IF v_plat = 0 OR v_plat <> v_rec OR v_rec <> v_cles OR v_a + v_b + :ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20505, 'ECART : reconstruction differente');
    END IF;
    DBMS_OUTPUT.PUT_LINE('A5 RECONSTRUCTION : FICHIER A PLAT ET SIX TABLES RETROUVES A L''IDENTIQUE');
END;
/
