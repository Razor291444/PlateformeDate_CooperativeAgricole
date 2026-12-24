/*
 * 07_vue_materialisee_avant.sql
 * L5, vue materialisee : meilleur site de chaque mois, mesure AVANT.
 * Requete Q8 reprise de sql/03_queries/10_requetes_metier.sql : le chiffre
 * d'affaires est recalcule depuis toutes les commandes a chaque execution.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
COLUMN site FORMAT A30

-- Repartir sans la vue, pour que la mesure AVANT puisse etre rejouee
DROP MATERIALIZED VIEW IF EXISTS MV_CA_SITE_MOIS;

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Meilleur site de chaque mois, AVANT ===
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
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));