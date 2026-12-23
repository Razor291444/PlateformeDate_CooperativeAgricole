/*
 * 06_places_apres.sql
 * L5, requete lente 3 : quantite deja vendue d'un panier, mesure APRES index.
 * La requete ne change pas : seul l'index est ajoute. Il contient les trois
 * colonnes utiles, donc Oracle n'a plus besoin d'ouvrir la table COMMANDE.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
COLUMN segment_name FORMAT A25

PROMPT
PROMPT === Creation de l'index ===
CREATE INDEX IF NOT EXISTS IX_CMD_PANIER_STATUT
    ON COMMANDE (id_panier, statut, nb_places);

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 3 : quantite deja vendue du panier 1000, APRES ===
SELECT NVL(SUM(nb_places), 0) AS places_vendues
  FROM COMMANDE
 WHERE id_panier = 1000
   AND statut = 'CONFIRMEE';

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));

-- Un index prend de la place et doit etre mis a jour a chaque commande.
PROMPT
PROMPT === Place occupee par l'index ===
SELECT segment_name, blocks, ROUND(bytes / 1024 / 1024, 1) AS taille_mo
  FROM USER_SEGMENTS
 WHERE segment_name IN ('COMMANDE', 'IX_CMD_PANIER_STATUT')
 ORDER BY segment_name;