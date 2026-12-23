/*
 * 05_places_avant.sql
 * L5, requete lente 3 : quantite deja vendue d'un panier, mesure AVANT index.
 * Requete reprise du trigger TRG_CMD_CAPACITE (contrainte C3), qui l'execute
 * a chaque confirmation de commande. Le panier 1000 sert d'exemple.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF

-- Repartir sans l'index, pour que la mesure AVANT puisse etre rejouee
DROP INDEX IF EXISTS IX_CMD_PANIER_STATUT;

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 3 : quantite deja vendue du panier 1000, AVANT ===
SELECT NVL(SUM(nb_places), 0) AS places_vendues
  FROM COMMANDE
 WHERE id_panier = 1000
   AND statut = 'CONFIRMEE';

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));