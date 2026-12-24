/*
 * 03_a6_consulter_vue.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3, mesure APRES : la meme question que 01, posee a MV_CA_SITE_MOIS.
 * Requete d'Amine : sql/07_performance/08_vue_materialisee_apres.sql, commit 5a7e679.
 * Lecture seule.
 */
SET LINESIZE 160 PAGESIZE 200 SERVEROUTPUT OFF TAB OFF TIMING ON
COLUMN site FORMAT A30

ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === A6, vue materialisee : meilleur site de chaque mois ===
SELECT *
  FROM (
    SELECT mois, site, ca_mensuel,
           RANK() OVER (PARTITION BY mois ORDER BY ca_mensuel DESC) AS rang
      FROM MV_CA_SITE_MOIS
  )
 WHERE rang = 1
 ORDER BY mois;

PROMPT
PROMPT === Plan reel (Buffers : lectures logiques ; A-Time : temps du plan) ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
SET TIMING OFF
