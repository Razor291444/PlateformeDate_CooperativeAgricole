/*
 * 01_a6_calcul_direct.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3, mesure AVANT : meilleur site de chaque mois, recalcule depuis les
 * tables normalisees COMMANDE, PANIER et SITE.
 *
 * Requete Q8 de Yasmine, mesuree d'abord par Amine :
 *   sql/07_performance/07_vue_materialisee_avant.sql, commit 5a7e679.
 * Difference : ce script ne supprime rien. Lecture seule.
 */
SET LINESIZE 160 PAGESIZE 200 SERVEROUTPUT OFF TAB OFF TIMING ON
COLUMN site FORMAT A30

-- Oracle note le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === A6, calcul direct : meilleur site de chaque mois ===
SELECT *
  FROM (
    SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois,
           s.nom AS site,
           SUM(cmd.montant) AS ca_mensuel,
           RANK() OVER (
               PARTITION BY TO_CHAR(cmd.date_commande, 'YYYY-MM')
               ORDER BY SUM(cmd.montant) DESC
           ) AS rang
      FROM COMMANDE cmd
      JOIN PANIER p ON p.id_panier = cmd.id_panier
      JOIN SITE s   ON s.id_site   = p.id_site
     WHERE cmd.statut = 'CONFIRMEE'
     GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom
  )
 WHERE rang = 1
 ORDER BY mois;

PROMPT
PROMPT === Plan reel (Buffers : lectures logiques ; A-Time : temps du plan) ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
SET TIMING OFF
