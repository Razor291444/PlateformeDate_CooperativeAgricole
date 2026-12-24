/*
 * a5_bcnf_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : la decomposition BCNF proposee pour CLIENT_SOURCE est-elle sans perte ?
 * Copies A5 seulement. Lecture seule. Apres a5_07_bcnf_client.sql.
 *
 * Chaque controle est une assertion. Tous sont affiches, puis la moindre difference
 * leve ORA-20506 : SQL*Plus rend un code non nul et la conclusion n'est pas ecrite.
 * a5_bcnf_negatif_test.sh verifie que ce test sait echouer.
 */
SET LINESIZE 160 PAGESIZE 50 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT
PROMPT === A5, BCNF de CLIENT_SOURCE : decomposition d'essai et reconstruction ===
DECLARE
    v_echecs NUMBER := 0;
    v_copie NUMBER; v_rec NUMBER; v_cles NUMBER; v_nuls NUMBER; v_a NUMBER; v_b NUMBER; v_n NUMBER;
    PROCEDURE exiger(p_texte VARCHAR2, p_obtenu NUMBER, p_attendu NUMBER) IS
        v_ok BOOLEAN := NVL(p_obtenu = p_attendu, FALSE);
    BEGIN
        IF NOT v_ok THEN v_echecs := v_echecs + 1; END IF;
        DBMS_OUTPUT.PUT_LINE('  ' || CASE WHEN v_ok THEN 'OK   ' ELSE 'ECART' END || ' ' || RPAD(p_texte, 66)
            || LPAD(NVL(TO_CHAR(p_obtenu), 'NULL'), 7) || '  attendu ' || p_attendu);
    END;
BEGIN
    SELECT COUNT(*) INTO v_copie FROM A5_CLIENT_SOURCE;
    IF v_copie = 0 THEN RAISE_APPLICATION_ERROR(-20506, 'A5_CLIENT_SOURCE est vide : rien n''est demontre'); END IF;
    SELECT COUNT(*), COUNT(DISTINCT id_client_source), COUNT(*) - COUNT(id_client_source)
      INTO v_rec, v_cles, v_nuls FROM V_A5_BCNF_RECONSTRUITE;
    -- MINUS elimine les doublons : lignes et identifiants distincts sont controles aussi.
    SELECT COUNT(*) INTO v_a FROM (
        SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source
          FROM A5_CLIENT_SOURCE
        MINUS
        SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source
          FROM V_A5_BCNF_RECONSTRUITE);
    SELECT COUNT(*) INTO v_b FROM (
        SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source
          FROM V_A5_BCNF_RECONSTRUITE
        MINUS
        SELECT id_client_source, id_site_origine, id_personne, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source
          FROM A5_CLIENT_SOURCE);
    exiger('Lignes reconstruites = lignes de A5_CLIENT_SOURCE', v_rec, v_copie);
    exiger('Identifiants reconstruits distincts', v_cles, v_copie);
    exiger('Identifiants reconstruits NULL', v_nuls, 0);
    exiger('A5_CLIENT_SOURCE MINUS reconstruction, neuf colonnes', v_a, 0);
    exiger('Reconstruction MINUS A5_CLIENT_SOURCE, neuf colonnes', v_b, 0);

    -- Regles entre tables, qu'aucune cle ne garantit
    SELECT COUNT(*) INTO v_n FROM A5_BCNF_CLIENT c LEFT JOIN A5_BCNF_SANS_COURRIEL s ON s.id_client_source = c.id_client_source
     WHERE (c.email_source IS NULL AND s.id_client_source IS NULL) OR (c.email_source IS NOT NULL AND s.id_client_source IS NOT NULL);
    exiger('Clients mal classes, avec ou sans courriel', v_n, 0);
    SELECT COUNT(*) INTO v_n FROM A5_BCNF_COURRIEL m JOIN A5_PERSONNE p ON p.id_personne = m.id_personne
     WHERE DECODE(LOWER(TRIM(m.email_source)), p.courriel_normalise, 0, 1) = 1;
    exiger('Courriel source en desaccord avec la personne, une fois normalise', v_n, 0);

    -- Pour information : la violation de la BCNF cree-t-elle une repetition dans ce jeu ?
    SELECT COUNT(*) INTO v_n FROM (SELECT email_source FROM A5_CLIENT_SOURCE WHERE email_source IS NOT NULL GROUP BY email_source HAVING COUNT(*) > 1);
    DBMS_OUTPUT.PUT_LINE('  INFO  Courriels source portes par plusieurs clients : ' || v_n);

    IF v_echecs > 0 THEN
        RAISE_APPLICATION_ERROR(-20506, 'BCNF : ' || v_echecs || ' controle(s) en echec, reconstruction NON conforme');
    END IF;
    DBMS_OUTPUT.PUT_LINE('A5 BCNF : CLIENT_SOURCE RECONSTRUITE A L''IDENTIQUE (copies de demonstration)');
END;
/
