/*
 * a5_bcnf_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : la decomposition BCNF proposee pour CLIENT_SOURCE est-elle sans perte ?
 * Copies A5 seulement. Lecture seule. Apres a5_07_bcnf_client.sql.
 */
SET LINESIZE 160 PAGESIZE 50 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT
PROMPT === A5, BCNF de CLIENT_SOURCE : decomposition d'essai et reconstruction ===
WITH reconstruit AS (
    SELECT c.id_client_source, c.id_site_origine, m.id_personne, c.nom_source, c.prenom_source, c.email_source, c.telephone_source, c.ville_source, c.date_inscription_source
      FROM A5_BCNF_CLIENT c JOIN A5_BCNF_COURRIEL m ON m.email_source = c.email_source
    UNION ALL
    SELECT c.id_client_source, c.id_site_origine, s.id_personne, c.nom_source, c.prenom_source, c.email_source, c.telephone_source, c.ville_source, c.date_inscription_source
      FROM A5_BCNF_CLIENT c JOIN A5_BCNF_SANS_COURRIEL s ON s.id_client_source = c.id_client_source)
SELECT (SELECT COUNT(*) FROM A5_CLIENT_SOURCE) AS clients, (SELECT COUNT(*) FROM reconstruit) AS reconstruits,
       (SELECT COUNT(DISTINCT id_client_source) FROM reconstruit) AS cles,
       (SELECT COUNT(*) FROM (SELECT * FROM A5_CLIENT_SOURCE MINUS SELECT * FROM reconstruit)) AS clients_moins_rec,
       (SELECT COUNT(*) FROM (SELECT * FROM reconstruit MINUS SELECT * FROM A5_CLIENT_SOURCE)) AS rec_moins_clients
  FROM DUAL;
PROMPT
PROMPT Requete executee :
LIST
PROMPT
DECLARE
    v_c NUMBER; v_m NUMBER; v_s NUMBER; v_partages NUMBER; v_mal NUMBER; v_norm NUMBER; v_ecarts NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_c FROM A5_BCNF_CLIENT;
    SELECT COUNT(*) INTO v_m FROM A5_BCNF_COURRIEL;
    SELECT COUNT(*) INTO v_s FROM A5_BCNF_SANS_COURRIEL;
    SELECT COUNT(*) INTO v_partages FROM (SELECT email_source FROM A5_CLIENT_SOURCE WHERE email_source IS NOT NULL GROUP BY email_source HAVING COUNT(*) > 1);
    -- Regle entre tables, qu'aucune cle ne garantit : une ligne "sans courriel" si et seulement si le courriel est absent
    SELECT COUNT(*) INTO v_mal FROM A5_BCNF_CLIENT c LEFT JOIN A5_BCNF_SANS_COURRIEL s ON s.id_client_source = c.id_client_source
     WHERE (c.email_source IS NULL AND s.id_client_source IS NULL) OR (c.email_source IS NOT NULL AND s.id_client_source IS NOT NULL);
    SELECT COUNT(*) INTO v_norm FROM A5_BCNF_COURRIEL m JOIN A5_PERSONNE p ON p.id_personne = m.id_personne
     WHERE DECODE(LOWER(TRIM(m.email_source)), p.courriel_normalise, 0, 1) = 1;
    SELECT COUNT(*) INTO v_ecarts FROM (
        (SELECT id_client_source, id_personne FROM A5_CLIENT_SOURCE
         MINUS (SELECT c.id_client_source, m.id_personne FROM A5_BCNF_CLIENT c JOIN A5_BCNF_COURRIEL m ON m.email_source = c.email_source
                UNION ALL SELECT id_client_source, id_personne FROM A5_BCNF_SANS_COURRIEL)));
    DBMS_OUTPUT.PUT_LINE('A5_BCNF_CLIENT : ' || v_c || ' lignes ; A5_BCNF_COURRIEL : ' || v_m || ' ; A5_BCNF_SANS_COURRIEL : ' || v_s);
    DBMS_OUTPUT.PUT_LINE('Courriels source portes par plusieurs clients (repetition reelle) : ' || v_partages);
    DBMS_OUTPUT.PUT_LINE('Clients mal classes, avec ou sans courriel : ' || v_mal);
    DBMS_OUTPUT.PUT_LINE('Courriel source different du courriel de la personne, apres normalisation : ' || v_norm);
    IF v_ecarts + v_mal + v_norm > 0 OR v_m + v_s = 0 THEN RAISE_APPLICATION_ERROR(-20506, 'ECART : decomposition BCNF'); END IF;
    DBMS_OUTPUT.PUT_LINE('A5 BCNF : CLIENT_SOURCE RECONSTRUITE A L''IDENTIQUE (copies de demonstration)');
END;
/
