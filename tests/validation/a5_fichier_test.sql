/*
 * a5_fichier_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : le fichier relu (A5_PLAT) contient toutes les commandes, une seule fois, et
 * les memes valeurs que la base. Lecture seule, sauf une modification annulee.
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT
PROMPT === A5, fichier a plat relu, compare a la base ===
SELECT COUNT(*) AS lignes, COUNT(id_commande) AS sans_null, COUNT(DISTINCT id_commande) AS distincts,
       COUNT(*) - COUNT(id_groupe) AS sans_groupe, COUNT(*) - COUNT(client_email_source) AS sans_courriel
  FROM A5_PLAT;
PROMPT Requete executee :
LIST
DECLARE
    n NUMBER; m NUMBER;
    PROCEDURE verifier(p_texte VARCHAR2, p_obtenu NUMBER, p_attendu NUMBER) IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE('  ' || CASE WHEN p_obtenu = p_attendu THEN 'OK   ' ELSE 'ECART' END || ' '
            || RPAD(p_texte, 66) || LPAD(p_obtenu, 8) || '  attendu ' || p_attendu);
        IF p_obtenu <> p_attendu OR p_obtenu IS NULL THEN RAISE_APPLICATION_ERROR(-20502, 'ECART : ' || p_texte); END IF;
    END;
    FUNCTION differences RETURN NUMBER IS
        v NUMBER;
    BEGIN      -- toutes les colonnes, dans les deux sens
        SELECT (SELECT COUNT(*) FROM (SELECT * FROM A5_PLAT MINUS SELECT * FROM V_A5_COMMANDE_PLATE))
             + (SELECT COUNT(*) FROM (SELECT * FROM V_A5_COMMANDE_PLATE MINUS SELECT * FROM A5_PLAT)) INTO v FROM DUAL;
        RETURN v;
    END;
BEGIN
    SELECT COUNT(*) INTO m FROM COMMANDE;
    SELECT COUNT(*) INTO n FROM A5_PLAT;                               verifier('Lignes du fichier = commandes chargees', n, m);
    SELECT COUNT(DISTINCT id_commande) INTO n FROM A5_PLAT;            verifier('id_commande distincts', n, m);
    SELECT COUNT(*) INTO n FROM A5_PLAT WHERE id_commande IS NULL;     verifier('id_commande NULL', n, 0);
    SELECT COUNT(*) INTO n FROM (SELECT id_commande FROM V_A5_COMMANDE_PLATE GROUP BY id_commande HAVING COUNT(*) > 1);
                                                                       verifier('Commandes multipliees par les jointures', n, 0);
    verifier('Differences fichier / base, 30 colonnes, deux sens', differences, 0);
    -- Le controle precedent sait-il voir une erreur ? Une valeur changee, puis annulee.
    UPDATE A5_PLAT SET panier_libelle = panier_libelle || '?' WHERE id_commande = (SELECT MIN(id_commande) FROM A5_PLAT);
    n := differences; ROLLBACK;
    verifier('  ... et avec une valeur modifiee expres (annulee ensuite)', n, 2);

    DBMS_OUTPUT.PUT_LINE('Cas particuliers');
    SELECT COUNT(*) INTO m FROM COMMANDE WHERE id_groupe IS NULL;
    SELECT COUNT(*) INTO n FROM A5_PLAT WHERE id_groupe IS NULL;       verifier('Commandes sans groupe, conservees', n, m);
    SELECT COUNT(*) INTO m FROM COMMANDE o JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source WHERE c.email_source IS NULL;
    SELECT COUNT(*) INTO n FROM A5_PLAT WHERE client_email_source IS NULL; verifier('Commandes de clients sans courriel, conservees', n, m);
    SELECT COUNT(*) INTO m FROM CLIENT_SOURCE WHERE email_source IS NULL;
    SELECT COUNT(DISTINCT id_personne) INTO n FROM A5_PLAT WHERE personne_courriel_normalise IS NULL;
                                                                       verifier('Clients sans courriel : une personne chacun', n, m);
    SELECT COUNT(*) INTO m FROM (SELECT id_personne FROM CLIENT_SOURCE GROUP BY id_personne HAVING COUNT(*) > 1);
    SELECT COUNT(*) INTO n FROM (SELECT id_personne FROM A5_PLAT GROUP BY id_personne HAVING COUNT(DISTINCT id_client_source) > 1);
                                                                       verifier('Personnes ayant plusieurs clients sources', n, m);
    SELECT COUNT(*) INTO m FROM COMMANDE o JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
                                            JOIN PANIER p ON p.id_panier = o.id_panier WHERE c.id_site_origine <> p.id_site;
    SELECT COUNT(*) INTO n FROM A5_PLAT WHERE client_site_id <> panier_site_id;
                                                                       verifier('Commandes ou site du client <> site du panier', n, m);
    SELECT COUNT(*) INTO n FROM A5_PLAT WHERE NVL(LOWER(TRIM(client_email_source)), '-') <> NVL(personne_courriel_normalise, '-');
                                                                       verifier('Courriel source incoherent avec la personne', n, 0);
    DBMS_OUTPUT.PUT_LINE('A5 FICHIER : TOUS LES CONTROLES SONT PASSES');
END;
/
