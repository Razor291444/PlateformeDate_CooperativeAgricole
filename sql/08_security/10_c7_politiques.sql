/*
 * 10_c7_politiques.sql  (Ahmed Moubarak LAHLYAL - membre C)
 * C7 : regles de la securite par ligne (VPD). A lancer par le PROPRIETAIRE du
 * schema, apres C6. Sans effet tant que 11_c7_activer.sql n'est pas lance.
 *
 * Oracle ajoute la condition rendue par ces fonctions a toute requete sur la
 * table, quel que soit le chemin : table, vue, package ou droit donne par erreur.
 *
 * Identite : SESSION_USER, fixe par Oracle a la connexion. Sites autorises :
 * COMPTE_SITE (C6), geree par le proprietaire seul. Un compte absent de cette
 * table ne voit aucune commande. Un compte "tous sites" (analyste, operateur) y
 * a une ligne par site.
 */
CREATE OR REPLACE PACKAGE PKG_C7_SECURITE AS
    FUNCTION commandes_du_site(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2;
    FUNCTION paniers_du_site(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2;
    FUNCTION contacts_masques(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2;
END PKG_C7_SECURITE;
/
SHOW ERRORS PACKAGE PKG_C7_SECURITE

CREATE OR REPLACE PACKAGE BODY PKG_C7_SECURITE AS
    -- Le proprietaire charge et administre les donnees : il n'est pas filtre.
    FUNCTION proprietaire(p_schema VARCHAR2) RETURN BOOLEAN IS
    BEGIN
        RETURN SYS_CONTEXT('USERENV', 'SESSION_USER') = p_schema;
    END;

    FUNCTION sites(p_schema VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        RETURN '(SELECT a.id_site FROM ' || p_schema || '.COMPTE_SITE a'
            || ' WHERE a.compte = SYS_CONTEXT(''USERENV'', ''SESSION_USER''))';
    END;

    -- Le site d'une commande est celui de son panier.
    FUNCTION commandes_du_site(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        IF proprietaire(p_schema) THEN RETURN NULL; END IF;
        RETURN 'id_panier IN (SELECT p.id_panier FROM ' || p_schema || '.PANIER p'
            || ' WHERE p.id_site IN ' || sites(p_schema) || ')';
    END;

    -- Ecriture seulement. Sans cette regle, un compte limite a un site pourrait
    -- baisser la capacite d'un panier dont il ne voit pas les commandes :
    -- TRG_PANIER_GARDE compterait alors 0 place confirmee.
    FUNCTION paniers_du_site(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        IF proprietaire(p_schema) THEN RETURN NULL; END IF;
        RETURN 'id_site IN ' || sites(p_schema);
    END;

    -- Condition toujours fausse : Oracle rend NULL dans les colonnes declarees
    -- sensibles par 11_c7_activer.sql, sans retirer de ligne.
    FUNCTION contacts_masques(p_schema VARCHAR2, p_objet VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        IF proprietaire(p_schema) THEN RETURN NULL; END IF;
        RETURN '1 = 0';
    END;
END PKG_C7_SECURITE;
/
SHOW ERRORS PACKAGE BODY PKG_C7_SECURITE
