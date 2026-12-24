/*
 * a5_05_decomposer.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : decompose A5_PLAT (le fichier relu) en six relations, par projection.
 * Les tables du projet ne sont pas lues ici : tout vient du fichier a plat.
 *   @a5_05_decomposer.sql <JETON>
 *
 * Chaque PRIMARY KEY est aussi un controle : si un meme identifiant avait deux
 * descriptions dans le fichier, SELECT DISTINCT donnerait deux lignes et la creation
 * de la cle echouerait (ORA-02437).
 */
SET LINESIZE 160 PAGESIZE 100 TAB OFF FEEDBACK OFF
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE JETON = '&1'
PROMPT
PROMPT === A5, decomposition du fichier a plat en 3NF ===

-- SITE : les deux roles sont reunis. UNION retire les doublons.
@@a5_inscrire.sql AVANT A5_SITE TABLE
CREATE TABLE A5_SITE AS
SELECT client_site_id AS id_site, client_site_nom AS nom, client_site_ville AS ville, client_site_role AS role FROM A5_PLAT
UNION
SELECT panier_site_id, panier_site_nom, panier_site_ville, panier_site_role FROM A5_PLAT;
@@a5_inscrire.sql APRES A5_SITE TABLE
ALTER TABLE A5_SITE ADD CONSTRAINT A5_PK_SITE PRIMARY KEY (id_site);

@@a5_inscrire.sql AVANT A5_PERSONNE TABLE
CREATE TABLE A5_PERSONNE AS
SELECT DISTINCT id_personne, personne_courriel_normalise AS courriel_normalise FROM A5_PLAT;
@@a5_inscrire.sql APRES A5_PERSONNE TABLE
ALTER TABLE A5_PERSONNE ADD CONSTRAINT A5_PK_PERSONNE PRIMARY KEY (id_personne);
ALTER TABLE A5_PERSONNE ADD CONSTRAINT A5_UQ_COURRIEL UNIQUE (courriel_normalise);

@@a5_inscrire.sql AVANT A5_CLIENT_SOURCE TABLE
CREATE TABLE A5_CLIENT_SOURCE AS
SELECT DISTINCT id_client_source, client_site_id AS id_site_origine, id_personne,
       client_nom AS nom_source, client_prenom AS prenom_source, client_email_source AS email_source,
       client_telephone AS telephone_source, client_ville AS ville_source, client_date_inscription AS date_inscription_source
  FROM A5_PLAT;
@@a5_inscrire.sql APRES A5_CLIENT_SOURCE TABLE
ALTER TABLE A5_CLIENT_SOURCE ADD CONSTRAINT A5_PK_CLIENT PRIMARY KEY (id_client_source);
ALTER TABLE A5_CLIENT_SOURCE ADD CONSTRAINT A5_FK_CS_SITE FOREIGN KEY (id_site_origine) REFERENCES A5_SITE;
ALTER TABLE A5_CLIENT_SOURCE ADD CONSTRAINT A5_FK_CS_PERSONNE FOREIGN KEY (id_personne) REFERENCES A5_PERSONNE;

@@a5_inscrire.sql AVANT A5_PANIER TABLE
CREATE TABLE A5_PANIER AS
SELECT DISTINCT id_panier, panier_site_id AS id_site, panier_libelle AS libelle, panier_categorie AS categorie,
       panier_debut AS debut, panier_duree_minutes AS duree_minutes, panier_capacite AS capacite, panier_prix_unitaire AS prix_unitaire
  FROM A5_PLAT;
PROMPT Exemple, relation PANIER :
LIST
PROMPT
@@a5_inscrire.sql APRES A5_PANIER TABLE
ALTER TABLE A5_PANIER ADD CONSTRAINT A5_PK_PANIER PRIMARY KEY (id_panier);
ALTER TABLE A5_PANIER ADD CONSTRAINT A5_FK_PANIER_SITE FOREIGN KEY (id_site) REFERENCES A5_SITE;

@@a5_inscrire.sql AVANT A5_GROUPE TABLE
CREATE TABLE A5_GROUPE AS
SELECT DISTINCT id_groupe FROM A5_PLAT WHERE id_groupe IS NOT NULL;
@@a5_inscrire.sql APRES A5_GROUPE TABLE
ALTER TABLE A5_GROUPE ADD CONSTRAINT A5_PK_GROUPE PRIMARY KEY (id_groupe);

-- Pas de DISTINCT : une commande en double doit faire echouer la cle.
@@a5_inscrire.sql AVANT A5_COMMANDE TABLE
CREATE TABLE A5_COMMANDE AS
SELECT id_commande, id_client_source, id_panier, id_groupe, commande_date AS date_commande,
       commande_nb_places AS nb_places, commande_montant AS montant, commande_statut AS statut
  FROM A5_PLAT;
@@a5_inscrire.sql APRES A5_COMMANDE TABLE
ALTER TABLE A5_COMMANDE ADD CONSTRAINT A5_PK_COMMANDE PRIMARY KEY (id_commande);
ALTER TABLE A5_COMMANDE ADD CONSTRAINT A5_FK_CMD_CLIENT FOREIGN KEY (id_client_source) REFERENCES A5_CLIENT_SOURCE;
ALTER TABLE A5_COMMANDE ADD CONSTRAINT A5_FK_CMD_PANIER FOREIGN KEY (id_panier) REFERENCES A5_PANIER;
ALTER TABLE A5_COMMANDE ADD CONSTRAINT A5_FK_CMD_GROUPE FOREIGN KEY (id_groupe) REFERENCES A5_GROUPE;

COLUMN relation FORMAT A20
COLUMN cle FORMAT A20
SELECT relation, cle, lignes, colonnes, lignes * colonnes AS valeurs FROM (
    SELECT 0 AS o, 'Fichier a plat' AS relation, 'id_commande' AS cle, (SELECT COUNT(*) FROM A5_PLAT) AS lignes, 30 AS colonnes FROM DUAL
    UNION ALL SELECT 1, 'SITE', 'id_site', COUNT(*), 4 FROM A5_SITE
    UNION ALL SELECT 2, 'PERSONNE', 'id_personne', COUNT(*), 2 FROM A5_PERSONNE
    UNION ALL SELECT 3, 'CLIENT_SOURCE', 'id_client_source', COUNT(*), 9 FROM A5_CLIENT_SOURCE
    UNION ALL SELECT 4, 'PANIER', 'id_panier', COUNT(*), 8 FROM A5_PANIER
    UNION ALL SELECT 5, 'GROUPE', 'id_groupe', COUNT(*), 1 FROM A5_GROUPE
    UNION ALL SELECT 6, 'COMMANDE', 'id_commande', COUNT(*), 8 FROM A5_COMMANDE)
 ORDER BY o;

COLUMN contrainte FORMAT A20
COLUMN type FORMAT A4
COLUMN etat FORMAT A20
PROMPT
PROMPT Cles creees et validees (P : primaire, U : unique, R : etrangere)
SELECT table_name AS relation, constraint_name AS contrainte, constraint_type AS type, status || ' ' || validated AS etat
  FROM USER_CONSTRAINTS
 WHERE constraint_name LIKE 'A5\_%' ESCAPE '\' AND constraint_type IN ('P', 'U', 'R')
 ORDER BY DECODE(constraint_type, 'P', 1, 'U', 2, 3), table_name, constraint_name;
