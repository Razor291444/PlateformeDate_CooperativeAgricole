/*
 * a5_dependances_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : dependances fonctionnelles sur le fichier relu (A5_PLAT).
 * X -> Y tient sur les donnees si aucune valeur de X n'a deux descriptions Y. Les
 * NULL de Y sont compares comme des valeurs. Un jeu de donnees peut refuter une
 * dependance, jamais la prouver : les garanties viennent des regles et des cles.
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT
PROMPT === A5, dependances fonctionnelles sur le fichier a plat ===
DECLARE
    c_client CONSTANT VARCHAR2(400) := 'client_nom, client_prenom, client_email_source, client_telephone, client_ville, client_date_inscription, id_personne, client_site_id';
    c_panier CONSTANT VARCHAR2(400) := 'panier_libelle, panier_categorie, panier_debut, panier_duree_minutes, panier_capacite, panier_prix_unitaire, panier_site_id';
    -- Nombre de valeurs de X qui ont plusieurs descriptions Y
    FUNCTION violations(x VARCHAR2, y VARCHAR2, p_ou VARCHAR2 DEFAULT '1 = 1') RETURN NUMBER IS
        n NUMBER;
    BEGIN
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM (SELECT ' || x || ' FROM (SELECT DISTINCT ' || x || ', ' || y
            || ' FROM A5_PLAT WHERE ' || p_ou || ') GROUP BY ' || x || ' HAVING COUNT(*) > 1)' INTO n;
        RETURN n;
    END;
    PROCEDURE retenue(p_texte VARCHAR2, x VARCHAR2, y VARCHAR2, p_ou VARCHAR2 DEFAULT '1 = 1') IS
        n NUMBER := violations(x, y, p_ou);
    BEGIN
        DBMS_OUTPUT.PUT_LINE('  ' || CASE n WHEN 0 THEN 'OK   ' ELSE 'ECART' END || ' ' || RPAD(p_texte, 84) || LPAD(n, 6) || ' exception(s)');
        IF n > 0 THEN RAISE_APPLICATION_ERROR(-20503, 'ECART : ' || p_texte); END IF;
    END;
    PROCEDURE fausse(p_texte VARCHAR2, x VARCHAR2, y VARCHAR2, p_ou VARCHAR2 DEFAULT '1 = 1') IS
        n NUMBER := violations(x, y, p_ou);
    BEGIN
        DBMS_OUTPUT.PUT_LINE('  FAUX  ' || RPAD(p_texte, 84) || LPAD(n, 6) || ' exception(s)');
        IF n = 0 THEN RAISE_APPLICATION_ERROR(-20504, 'ECART, aucun contre-exemple : ' || p_texte); END IF;
    END;
    PROCEDURE observee(p_texte VARCHAR2, x VARCHAR2, y VARCHAR2, p_ou VARCHAR2 DEFAULT '1 = 1') IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE('  VU    ' || RPAD(p_texte, 84) || LPAD(violations(x, y, p_ou), 6) || ' exception(s)');
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE('Retenues : garanties par une regle et une cle du schema');
    retenue('id_commande -> date, quantite, montant, statut, groupe, client, panier', 'id_commande',
            'commande_date, commande_nb_places, commande_montant, commande_statut, id_groupe, id_client_source, id_panier');
    retenue('id_client_source -> attributs source, id_personne, client_site_id', 'id_client_source', c_client);
    retenue('id_personne -> courriel normalise', 'id_personne', 'personne_courriel_normalise');
    retenue('id_panier -> attributs du panier, panier_site_id', 'id_panier', c_panier);
    retenue('client_site_id -> nom, ville, role', 'client_site_id', 'client_site_nom, client_site_ville, client_site_role');
    retenue('panier_site_id -> nom, ville, role', 'panier_site_id', 'panier_site_nom, panier_site_ville, panier_site_role');
    retenue('courriel normalise -> id_personne, seulement s''il est present', 'personne_courriel_normalise', 'id_personne',
            'personne_courriel_normalise IS NOT NULL');
    DBMS_OUTPUT.PUT_LINE('Refusees : contre-exemples dans les donnees');
    fausse('courriel normalise -> id_personne, avec les absents (NULL : plusieurs personnes)', 'personne_courriel_normalise', 'id_personne');
    fausse('nom, prenom -> id_personne', 'client_nom, client_prenom', 'id_personne');
    fausse('id_personne -> id_client_source', 'id_personne', 'id_client_source');
    fausse('courriel normalise present -> attributs source du client', 'personne_courriel_normalise',
           'client_nom, client_prenom, client_email_source, client_telephone, client_ville, client_date_inscription', 'personne_courriel_normalise IS NOT NULL');
    fausse('id_groupe present -> id_client_source', 'id_groupe', 'id_client_source', 'id_groupe IS NOT NULL');
    fausse('id_groupe present -> panier_site_id', 'id_groupe', 'panier_site_id', 'id_groupe IS NOT NULL');
    DBMS_OUTPUT.PUT_LINE('Observees seulement : aucune regle ne les garantit, elles ne sont pas retenues');
    observee('id_panier, quantite -> montant (= quantite x prix unitaire)', 'id_panier, commande_nb_places', 'commande_montant');
    observee('client_site_id -> client_ville', 'client_site_id', 'client_ville');
    observee('panier_site_nom -> panier_site_id', 'panier_site_nom', 'panier_site_id');
    observee('panier_libelle -> id_panier', 'panier_libelle', 'id_panier');
    observee('id_groupe present -> commande_statut', 'id_groupe', 'commande_statut', 'id_groupe IS NOT NULL');
END;
/
PROMPT
PROMPT === Redondances : combien de fois une meme description est-elle recopiee ? ===
COLUMN description FORMAT A34
COLUMN moyenne FORMAT 999990.0
SELECT description, COUNT(*) AS valeurs, SUM(n) AS copies, ROUND(AVG(n), 1) AS moyenne, MAX(n) AS maximum
  FROM (SELECT '1. Site du panier' AS description, panier_site_id AS id, COUNT(*) AS n FROM A5_PLAT GROUP BY panier_site_id
        UNION ALL SELECT '2. Site d''origine du client', client_site_id, COUNT(*) FROM A5_PLAT GROUP BY client_site_id
        UNION ALL SELECT '3. Panier', id_panier, COUNT(*) FROM A5_PLAT GROUP BY id_panier
        UNION ALL SELECT '4. Client source', id_client_source, COUNT(*) FROM A5_PLAT GROUP BY id_client_source)
 GROUP BY description ORDER BY description;
PROMPT
PROMPT Requete executee :
LIST
PROMPT A5 DEPENDANCES : TOUS LES CONTROLES SONT PASSES
