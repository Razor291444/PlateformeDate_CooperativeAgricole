-- D4 : liens du siege vers les trois sites, vue globale et verification.
-- A lancer avec COOP, apres 01_fragments_sites.sql.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET VERIFY OFF

ACCEPT mdp_angers CHAR PROMPT 'Mot de passe SITE_ANGERS : ' HIDE
ACCEPT mdp_laval CHAR PROMPT 'Mot de passe SITE_LAVAL : ' HIDE
ACCEPT mdp_lemans CHAR PROMPT 'Mot de passe SITE_LEMANS : ' HIDE

PROMPT === 1. Liens ===
DROP DATABASE LINK IF EXISTS L_ANGERS;
DROP DATABASE LINK IF EXISTS L_LAVAL;
DROP DATABASE LINK IF EXISTS L_LEMANS;
CREATE DATABASE LINK L_ANGERS CONNECT TO SITE_ANGERS IDENTIFIED BY "&mdp_angers" USING '//localhost/FREEPDB1';
CREATE DATABASE LINK L_LAVAL CONNECT TO SITE_LAVAL IDENTIFIED BY "&mdp_laval" USING '//localhost/FREEPDB1';
CREATE DATABASE LINK L_LEMANS CONNECT TO SITE_LEMANS IDENTIFIED BY "&mdp_lemans" USING '//localhost/FREEPDB1';

PROMPT === 2. Vue globale ===
CREATE OR REPLACE VIEW V_COMMANDE_GLOBALE AS SELECT 2 AS id_site, c.* FROM COMMANDE@L_ANGERS c UNION ALL SELECT 3, c.* FROM COMMANDE@L_LAVAL c UNION ALL SELECT 4, c.* FROM COMMANDE@L_LEMANS c;

PROMPT === 3. Commandes par site : 169685, 81766, 118294 attendues ===
SELECT id_site, COUNT(*) AS nb_commandes FROM V_COMMANDE_GLOBALE GROUP BY id_site ORDER BY id_site;

PROMPT === 4. Doublons : deux nombres egaux attendus ===
SELECT COUNT(*) AS lignes, COUNT(DISTINCT id_commande) AS numeros_differents FROM V_COMMANDE_GLOBALE;

PROMPT === 5. Comparaison avec la base d'origine : 0 et 0 attendus ===
SELECT (SELECT COUNT(*) FROM (SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier MINUS SELECT * FROM V_COMMANDE_GLOBALE)) AS manquantes, (SELECT COUNT(*) FROM (SELECT * FROM V_COMMANDE_GLOBALE MINUS SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier)) AS en_trop FROM dual;
EXIT