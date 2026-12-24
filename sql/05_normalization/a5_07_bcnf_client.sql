/*
 * a5_07_bcnf_client.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : etude BCNF de CLIENT_SOURCE, sur les copies A5 seulement. PROPOSITION non
 * appliquee au modele du projet.
 *   @a5_07_bcnf_client.sql <JETON>          apres a5_05_decomposer.sql
 *
 * Regle R03 : un courriel present, une fois normalise, designe une seule personne. Donc
 * email_source -> id_personne quand le courriel est present, alors que email_source
 * n'est pas une cle de CLIENT_SOURCE. On separe :
 *   A5_BCNF_COURRIEL       email_source (cle) -> id_personne
 *   A5_BCNF_CLIENT         id_client_source (cle) -> site et attributs source, sans id_personne
 *   A5_BCNF_SANS_COURRIEL  id_client_source (cle) -> id_personne, clients sans courriel
 * V_A5_BCNF_RECONSTRUITE les reunit : c'est elle que teste a5_bcnf_test.sql.
 */
SET LINESIZE 160 PAGESIZE 50 TAB OFF FEEDBACK OFF VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE JETON = '&1'
@@a5_inscrire.sql AVANT A5_BCNF_COURRIEL TABLE
CREATE TABLE A5_BCNF_COURRIEL AS
SELECT DISTINCT email_source, id_personne FROM A5_CLIENT_SOURCE WHERE email_source IS NOT NULL;
@@a5_inscrire.sql APRES A5_BCNF_COURRIEL TABLE
-- La cle echouerait si un meme courriel source menait a deux personnes.
ALTER TABLE A5_BCNF_COURRIEL ADD CONSTRAINT A5_PK_BCNF_COURRIEL PRIMARY KEY (email_source);
ALTER TABLE A5_BCNF_COURRIEL ADD CONSTRAINT A5_FK_BCNF_PERSONNE FOREIGN KEY (id_personne) REFERENCES A5_PERSONNE;

@@a5_inscrire.sql AVANT A5_BCNF_CLIENT TABLE
CREATE TABLE A5_BCNF_CLIENT AS
SELECT id_client_source, id_site_origine, nom_source, prenom_source, email_source, telephone_source, ville_source, date_inscription_source
  FROM A5_CLIENT_SOURCE;
@@a5_inscrire.sql APRES A5_BCNF_CLIENT TABLE
ALTER TABLE A5_BCNF_CLIENT ADD CONSTRAINT A5_PK_BCNF_CLIENT PRIMARY KEY (id_client_source);
ALTER TABLE A5_BCNF_CLIENT ADD CONSTRAINT A5_FK_BCNF_COURRIEL FOREIGN KEY (email_source) REFERENCES A5_BCNF_COURRIEL;

@@a5_inscrire.sql AVANT A5_BCNF_SANS_COURRIEL TABLE
CREATE TABLE A5_BCNF_SANS_COURRIEL AS
SELECT id_client_source, id_personne FROM A5_CLIENT_SOURCE WHERE email_source IS NULL;
@@a5_inscrire.sql APRES A5_BCNF_SANS_COURRIEL TABLE
ALTER TABLE A5_BCNF_SANS_COURRIEL ADD CONSTRAINT A5_PK_BCNF_SANS PRIMARY KEY (id_client_source);
ALTER TABLE A5_BCNF_SANS_COURRIEL ADD CONSTRAINT A5_FK_BCNF_SANS_CLIENT FOREIGN KEY (id_client_source) REFERENCES A5_BCNF_CLIENT;
ALTER TABLE A5_BCNF_SANS_COURRIEL ADD CONSTRAINT A5_FK_BCNF_SANS_PERS FOREIGN KEY (id_personne) REFERENCES A5_PERSONNE;

-- Memes neuf colonnes, meme ordre que CLIENT_SOURCE. Les deux branches sont disjointes si
-- chaque client est bien classe : le test le verifie, la vue ne le garantit pas.
@@a5_inscrire.sql AVANT V_A5_BCNF_RECONSTRUITE VIEW
CREATE VIEW V_A5_BCNF_RECONSTRUITE AS
SELECT c.id_client_source, c.id_site_origine, m.id_personne, c.nom_source, c.prenom_source, c.email_source,
       c.telephone_source, c.ville_source, c.date_inscription_source
  FROM A5_BCNF_CLIENT c JOIN A5_BCNF_COURRIEL m ON m.email_source = c.email_source
UNION ALL
SELECT c.id_client_source, c.id_site_origine, s.id_personne, c.nom_source, c.prenom_source, c.email_source,
       c.telephone_source, c.ville_source, c.date_inscription_source
  FROM A5_BCNF_CLIENT c JOIN A5_BCNF_SANS_COURRIEL s ON s.id_client_source = c.id_client_source;
@@a5_inscrire.sql APRES V_A5_BCNF_RECONSTRUITE VIEW
