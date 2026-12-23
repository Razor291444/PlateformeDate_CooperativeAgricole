/*
 * controles_chargement.sql <fermes> <clients> <paniers> <commandes> <rejets> <somme des id rejetes>
 * PROPRIETAIRE, lecture seule. Les six parametres sont comptes dans les fichiers
 * CSV par l'installeur. Echoue au moindre ecart ; ne corrige jamais une donnee.
 *
 * Les valeurs C1 a C9 sont recalculees puis comparees a celles que Yasmine a
 * publiees dans README_L2.md.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_ecarts    PLS_INTEGER := 0;
    v_controles PLS_INTEGER := 0;

    PROCEDURE verifier(p_libelle VARCHAR2, p_attendu VARCHAR2, p_requete VARCHAR2) IS
        v VARCHAR2(4000);
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        v_controles := v_controles + 1;
        IF v = p_attendu THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || RPAD(p_libelle, 58) || v);
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || RPAD(p_libelle, 58) || v || ' (attendu ' || p_attendu || ')');
        END IF;
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Fichiers CSV et staging ===');
    verifier('fermes.csv', '&1', 'SELECT COUNT(*) FROM STG_FERMES');
    verifier('clients.csv', '&2', 'SELECT COUNT(*) FROM STG_CLIENTS');
    verifier('paniers.csv', '&3', 'SELECT COUNT(*) FROM STG_PANIERS');
    verifier('commandes.csv', '&4', 'SELECT COUNT(*) FROM STG_COMMANDES');

    DBMS_OUTPUT.PUT_LINE('=== Tables cibles et rejets ===');
    verifier('SITE', '&1', 'SELECT COUNT(*) FROM SITE');
    verifier('CLIENT_SOURCE', '&2', 'SELECT COUNT(*) FROM CLIENT_SOURCE');
    verifier('PANIER', '&3', 'SELECT COUNT(*) FROM PANIER');
    verifier('COMMANDE + rejets = commandes.csv', '&4', 'SELECT (SELECT COUNT(*) FROM COMMANDE) + &5 FROM DUAL');
    verifier('COMMANDE', '369745', 'SELECT COUNT(*) FROM COMMANDE');
    verifier('Commandes non chargees = commandes_rejetees.csv', '&5 / &6', 'SELECT COUNT(*) || '' / '' || SUM(s.id_commande)
        FROM STG_COMMANDES s WHERE NOT EXISTS (SELECT 1 FROM COMMANDE c WHERE c.id_commande = s.id_commande)');

    DBMS_OUTPUT.PUT_LINE('=== Correspondance ligne a ligne avec le staging (differences) ===');
    verifier('SITE', '0', 'SELECT COUNT(*) FROM STG_FERMES s JOIN SITE t ON t.id_site = s.id_ferme
        WHERE t.nom <> s.nom OR t.ville <> s.ville');
    verifier('CLIENT_SOURCE : site, nom, courriel, telephone', '0', 'SELECT COUNT(*) FROM STG_CLIENTS s
        LEFT JOIN CLIENT_SOURCE t ON t.id_client_source = s.id_client
        WHERE t.id_client_source IS NULL OR t.id_site_origine <> s.id_ferme OR DECODE(t.nom_source, s.nom, 0, 1) = 1
           OR DECODE(t.email_source, s.email, 0, 1) = 1 OR DECODE(t.telephone_source, s.telephone, 0, 1) = 1');
    verifier('CLIENT_SOURCE : personne de meme courriel normalise', '0', 'SELECT COUNT(*) FROM CLIENT_SOURCE c
        JOIN PERSONNE p ON p.id_personne = c.id_personne
        WHERE DECODE(p.courriel_normalise, LOWER(TRIM(c.email_source)), 0, 1) = 1');
    verifier('PANIER : site, capacite, prix, debut', '0', 'SELECT COUNT(*) FROM STG_PANIERS s
        LEFT JOIN PANIER t ON t.id_panier = s.id_panier
        WHERE t.id_panier IS NULL OR t.id_site <> s.id_ferme OR t.capacite <> s.capacite
           OR t.prix_unitaire <> s.prix_unitaire OR t.debut <> TO_TIMESTAMP(s.debut, ''YYYY-MM-DD HH24:MI:SS'')');
    verifier('COMMANDE : client, panier, groupe, places, montant, statut', '0', 'SELECT COUNT(*) FROM COMMANDE t
        LEFT JOIN STG_COMMANDES s ON s.id_commande = t.id_commande
        WHERE s.id_commande IS NULL OR t.id_client_source <> s.id_client OR t.id_panier <> s.id_panier
           OR DECODE(t.id_groupe, TO_NUMBER(REGEXP_REPLACE(TRIM(s.id_groupe), ''[^0-9]'', '''')), 0, 1) = 1
           OR t.nb_places <> s.nb_places OR t.montant <> s.montant OR t.statut <> s.statut');

    DBMS_OUTPUT.PUT_LINE('=== Valeurs de controle C1 a C9 ===');
    verifier('C1 personnes distinctes', '20472', 'SELECT COUNT(*) FROM PERSONNE');
    verifier('C2 non valides : panier absent, montant negatif, date', '354 = 260 + 30 + 64', 'SELECT COUNT(*) || '' = ''
        || SUM(absent) || '' + '' || SUM(negatif) || '' + '' || SUM(tardive) FROM (
        SELECT CASE WHEN p.id_panier IS NULL THEN 1 ELSE 0 END AS absent, CASE WHEN c.montant < 0 THEN 1 ELSE 0 END AS negatif,
               CASE WHEN c.date_commande > p.debut THEN 1 ELSE 0 END AS tardive
          FROM STG_COMMANDES c LEFT JOIN STG_PANIERS p ON p.id_panier = c.id_panier)
        WHERE absent + negatif + tardive > 0');
    verifier('C3 valides confirmees', '340714', 'SELECT COUNT(*) FROM COMMANDE WHERE statut = ''CONFIRMEE''');
    verifier('C4 jour le plus charge', '05/12/2026 : 4405', 'SELECT MAX(jour) KEEP (DENSE_RANK LAST ORDER BY nb) || '' : '' || MAX(nb)
        FROM (SELECT TO_CHAR(date_commande, ''DD/MM/YYYY'') AS jour, COUNT(*) AS nb FROM COMMANDE
               GROUP BY TO_CHAR(date_commande, ''DD/MM/YYYY''))');
    verifier('C5 chiffre d''affaires par site', '1=0 2=9231000 3=4415718 4=6391489', 'SELECT LISTAGG(id_site || ''='' || ca, '' '')
        WITHIN GROUP (ORDER BY id_site) FROM (SELECT s.id_site, NVL(SUM(c.montant), 0) AS ca FROM SITE s
          LEFT JOIN PANIER p ON p.id_site = s.id_site
          LEFT JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = ''CONFIRMEE'' GROUP BY s.id_site)');
    verifier('C6 personnes sur au moins deux sites', '12426', 'SELECT COUNT(*) FROM (SELECT x.id_personne FROM COMMANDE c
        JOIN CLIENT_SOURCE x ON x.id_client_source = c.id_client_source JOIN PANIER p ON p.id_panier = c.id_panier
        GROUP BY x.id_personne HAVING COUNT(DISTINCT p.id_site) >= 2)');
    verifier('C7 paniers en sur-reservation', '31', 'SELECT COUNT(*) FROM (SELECT p.id_panier FROM PANIER p
        JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = ''CONFIRMEE''
        GROUP BY p.id_panier, p.capacite HAVING SUM(c.nb_places) > p.capacite)');
    verifier('C8 groupes sur au moins deux sites', '1770', 'SELECT COUNT(*) FROM (SELECT c.id_groupe FROM COMMANDE c
        JOIN PANIER p ON p.id_panier = c.id_panier WHERE c.id_groupe IS NOT NULL
        GROUP BY c.id_groupe HAVING COUNT(DISTINCT p.id_site) >= 2)');
    verifier('C9 places par categorie (f, fr, l, m, v)', '136050 131966 133755 132409 133507', 'SELECT LISTAGG(nb, '' '')
        WITHIN GROUP (ORDER BY categorie) FROM (SELECT p.categorie, SUM(c.nb_places) AS nb FROM PANIER p
          JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = ''CONFIRMEE'' GROUP BY p.categorie)');
    verifier('Triggers metier reactives', '3', 'SELECT COUNT(*) FROM USER_TRIGGERS WHERE status = ''ENABLED''
        AND trigger_name IN (''TRG_CMD_R08'', ''TRG_CMD_CAPACITE'', ''TRG_PANIER_GARDE'')');

    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20906, v_ecarts || ' ecart(s) sur ' || v_controles || ' controles de chargement');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Chargement : les ' || v_controles || ' controles sont passes.');
END;
/
EXIT
