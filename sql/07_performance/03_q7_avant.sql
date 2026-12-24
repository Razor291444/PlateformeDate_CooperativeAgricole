/*
 * 03_q7_avant.sql
 * L5, requete lente 2 : meilleur client par panier, mesure AVANT optimisation.
 * Requete Q7 reprise telle quelle de sql/03_queries/10_requetes_metier.sql.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
COLUMN libelle FORMAT A25
COLUMN nom_source FORMAT A20

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 2 : meilleur client par panier, AVANT ===
SELECT * FROM (
SELECT cmd.id_panier,
       p.libelle,
       cmd.id_client_source,
       cs.nom_source,
       cmd.nb_places
  FROM COMMANDE cmd
  JOIN PANIER p        ON p.id_panier = cmd.id_panier
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = cmd.id_client_source
 WHERE cmd.nb_places = (
    SELECT MAX(c2.nb_places)
      FROM COMMANDE c2
     WHERE c2.id_panier = cmd.id_panier
       AND c2.statut = 'CONFIRMEE'
 )
   AND cmd.statut = 'CONFIRMEE'
 ORDER BY cmd.id_panier
) WHERE ROWNUM <= 30;

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));