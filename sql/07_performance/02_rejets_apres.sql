/*
 * 02_rejets_apres.sql
 * L5, requete lente 1 : resume des rejets, mesure APRES optimisation.
 * Les deux sous-requetes sont remplacees par un seul LEFT JOIN :
 * STG_PANIERS n'est plus lue qu'une fois.
 * Resultat attendu : 354, comme dans 01_rejets_avant.sql.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 1 : resume des rejets, APRES ===
SELECT COUNT(*) AS total_commandes_rejetees
  FROM STG_COMMANDES c
  LEFT JOIN STG_PANIERS p ON p.id_panier = c.id_panier
 WHERE c.montant < 0
    OR p.id_panier IS NULL
    OR TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
     > TO_TIMESTAMP(p.debut,         'YYYY-MM-DD HH24:MI:SS');

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));