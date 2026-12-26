-- D5 : panne simulee de Laval, puis remise en route.
-- A lancer en administrateur, apres 01 et 02. Le mot de passe de COOP est demande.
-- Les erreurs ORA-28000 pendant la panne sont attendues : le script continue.
WHENEVER SQLERROR CONTINUE
SET VERIFY OFF
ACCEPT mdp_coop CHAR PROMPT 'Mot de passe COOP : ' HIDE

PROMPT === 1. Panne : verrouillage de Laval ===
ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER USER SITE_LAVAL ACCOUNT LOCK;

PROMPT === 2. Pendant la panne, cote siege (nouvelle session) ===
CONNECT COOP/"&mdp_coop"@//localhost/FREEPDB1
PROMPT --- Angers : 169685 attendues
SELECT COUNT(*) AS angers FROM COMMANDE@L_ANGERS;
PROMPT --- Laval : erreur attendue
SELECT COUNT(*) AS laval FROM COMMANDE@L_LAVAL;
PROMPT --- Le Mans : 118294 attendues
SELECT COUNT(*) AS lemans FROM COMMANDE@L_LEMANS;
PROMPT --- Vue globale : erreur attendue
SELECT COUNT(*) AS total FROM V_COMMANDE_GLOBALE;
PROMPT --- Angers par la vue globale : erreur attendue
SELECT COUNT(*) AS angers_par_la_vue FROM V_COMMANDE_GLOBALE WHERE id_site = 2;

PROMPT === 3. Reprise : deverrouillage de Laval ===
CONNECT / AS SYSDBA
ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER USER SITE_LAVAL ACCOUNT UNLOCK;

PROMPT === 4. Apres la reprise : 169685, 81766, 118294, puis 0 et 0 attendus ===
CONNECT COOP/"&mdp_coop"@//localhost/FREEPDB1
SELECT id_site, COUNT(*) AS nb_commandes FROM V_COMMANDE_GLOBALE GROUP BY id_site ORDER BY id_site;
SELECT (SELECT COUNT(*) FROM (SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier MINUS SELECT * FROM V_COMMANDE_GLOBALE)) AS manquantes, (SELECT COUNT(*) FROM (SELECT * FROM V_COMMANDE_GLOBALE MINUS SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier)) AS en_trop FROM dual;
EXIT