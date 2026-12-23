/*
 * 02_c6_vues.sql  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : vues de restriction. A lancer par le PROPRIETAIRE du schema, apres C3.
 * Peut etre relance. Les roles ne recoivent aucun droit sur les tables : une
 * colonne absente de ces vues leur est inaccessible.
 *
 * Toutes les vues sont WITH READ ONLY.
 */
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

-- Sites autorises pour chaque compte d'agent. Geree par le proprietaire seul.
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM USER_TABLES WHERE table_name = 'COMPTE_SITE';
    IF v_nb = 0 THEN
        EXECUTE IMMEDIATE q'[
            CREATE TABLE COMPTE_SITE (
                compte  VARCHAR2(128 CHAR),
                id_site NUMBER(19,0),
                CONSTRAINT PK_COMPTE_SITE PRIMARY KEY (compte, id_site),
                CONSTRAINT CK_COMPTE_SITE_MAJ CHECK (compte = UPPER(compte))
            )]';
    END IF;
END;
/

-- Analyste : agregats, sans client ni identifiant de commande.
CREATE OR REPLACE VIEW V_STAT_VENTES AS
SELECT s.id_site, s.ville, p.categorie, TRUNC(c.date_commande, 'MM') AS mois,
       SUM(CASE WHEN c.statut = 'CONFIRMEE' THEN 1 ELSE 0 END)           AS commandes_confirmees,
       SUM(CASE WHEN c.statut = 'ANNULEE'   THEN 1 ELSE 0 END)           AS commandes_annulees,
       SUM(CASE WHEN c.statut = 'CONFIRMEE' THEN c.nb_places ELSE 0 END) AS places_confirmees,
       SUM(CASE WHEN c.statut = 'CONFIRMEE' THEN c.montant ELSE 0 END)   AS chiffre_affaires
  FROM COMMANDE c
  JOIN PANIER p ON p.id_panier = c.id_panier
  JOIN SITE s   ON s.id_site = p.id_site
 GROUP BY s.id_site, s.ville, p.categorie, TRUNC(c.date_commande, 'MM')
  WITH READ ONLY;

-- Analyste et operateur. places_restantes est negatif sur les paniers
-- historiquement sur-reserves : l'anomalie n'est pas masquee.
CREATE OR REPLACE VIEW V_PANIER_DISPO AS
SELECT p.id_panier, p.id_site, s.ville, p.libelle, p.categorie, p.debut, p.duree_minutes,
       p.capacite, p.prix_unitaire,
       NVL(c.places, 0)              AS places_confirmees,
       p.capacite - NVL(c.places, 0) AS places_restantes
  FROM PANIER p
  JOIN SITE s ON s.id_site = p.id_site
  LEFT JOIN (SELECT id_panier, SUM(nb_places) AS places
               FROM COMMANDE WHERE statut = 'CONFIRMEE' GROUP BY id_panier) c
    ON c.id_panier = p.id_panier
  WITH READ ONLY;

-- Agent de site : lignes des sites inscrits dans COMPTE_SITE pour le compte
-- CONNECTE. SESSION_USER est fixe par Oracle a la connexion ; ni CURRENT_SCHEMA
-- ni CLIENT_IDENTIFIER, modifiables par l'utilisateur, n'interviennent.
-- Le site d'une commande est celui de son panier.
CREATE OR REPLACE VIEW V_PANIER_SITE AS
SELECT d.id_panier, d.ville, d.libelle, d.categorie, d.debut, d.duree_minutes,
       d.capacite, d.places_confirmees, d.places_restantes
  FROM V_PANIER_DISPO d
 WHERE d.id_site IN (SELECT a.id_site FROM COMPTE_SITE a
                      WHERE a.compte = SYS_CONTEXT('USERENV', 'SESSION_USER'))
  WITH READ ONLY;

-- Nom et prenom servent a remettre le panier ; ni courriel ni telephone.
CREATE OR REPLACE VIEW V_COMMANDE_SITE AS
SELECT c.id_commande, c.id_panier, s.ville, p.libelle, p.debut,
       x.nom_source AS nom, x.prenom_source AS prenom,
       c.nb_places, c.montant, c.statut
  FROM COMMANDE c
  JOIN PANIER p        ON p.id_panier = c.id_panier
  JOIN SITE s          ON s.id_site = p.id_site
  JOIN CLIENT_SOURCE x ON x.id_client_source = c.id_client_source
 WHERE p.id_site IN (SELECT a.id_site FROM COMPTE_SITE a
                      WHERE a.compte = SYS_CONTEXT('USERENV', 'SESSION_USER'))
  WITH READ ONLY;

-- Operateur : tous les sites, comme le package. Le nom sert a retrouver le
-- client a transmettre au package ; ni courriel ni telephone.
CREATE OR REPLACE VIEW V_CLIENT_OPERATEUR AS
SELECT x.id_client_source, x.nom_source AS nom, x.prenom_source AS prenom, s.ville AS site_origine
  FROM CLIENT_SOURCE x JOIN SITE s ON s.id_site = x.id_site_origine
  WITH READ ONLY;

CREATE OR REPLACE VIEW V_COMMANDE_OPERATEUR AS
SELECT c.id_commande, c.id_groupe, c.id_client_source, c.id_panier, s.ville,
       c.date_commande, c.nb_places, c.montant, c.statut
  FROM COMMANDE c
  JOIN PANIER p ON p.id_panier = c.id_panier
  JOIN SITE s   ON s.id_site = p.id_site
  WITH READ ONLY;

-- Auditeur : le journal complet. Il ne contient ni nom, ni coordonnees (C1).
CREATE OR REPLACE VIEW V_AUDIT_COMMANDE AS
SELECT id_audit, operation, horodatage, utilisateur_bd, utilisateur_appli, id_commande,
       ancien_statut, nouveau_statut, ancien_nb_places, nouveau_nb_places,
       ancien_montant, nouveau_montant, ancien_id_panier, nouvel_id_panier,
       ancien_id_groupe, nouvel_id_groupe, ancien_id_client, nouvel_id_client,
       ancienne_date_cmd, nouvelle_date_cmd
  FROM AUDIT_COMMANDE
  WITH READ ONLY;

DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb
      FROM USER_VIEWS v JOIN USER_OBJECTS o ON o.object_name = v.view_name AND o.object_type = 'VIEW'
     WHERE o.status = 'VALID'
       AND v.view_name IN ('V_STAT_VENTES', 'V_PANIER_DISPO', 'V_PANIER_SITE', 'V_COMMANDE_SITE',
                           'V_CLIENT_OPERATEUR', 'V_COMMANDE_OPERATEUR', 'V_AUDIT_COMMANDE');
    IF v_nb <> 7 THEN
        RAISE_APPLICATION_ERROR(-20951, v_nb || '/7 vues valides');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : 7 vues valides et table COMPTE_SITE.');
END;
/
