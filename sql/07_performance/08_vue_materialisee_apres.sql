/*
 * 08_vue_materialisee_apres.sql
 * L5, vue materialisee : meilleur site de chaque mois, mesure APRES.
 * MV_CA_SITE_MOIS enregistre le chiffre d'affaires par site et par mois.
 * Elle n'est pas mise a jour toute seule (ON DEMAND) : pour l'actualiser,
 *   EXEC DBMS_MVIEW.REFRESH('MV_CA_SITE_MOIS', 'C')
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
COLUMN site FORMAT A30

DROP MATERIALIZED VIEW IF EXISTS MV_CA_SITE_MOIS;

PROMPT
PROMPT === Creation de la vue materialisee ===
CREATE MATERIALIZED VIEW MV_CA_SITE_MOIS
    BUILD IMMEDIATE
    REFRESH COMPLETE ON DEMAND
AS
SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois,
       s.nom AS site,
       SUM(cmd.montant) AS ca_mensuel,
       COUNT(*) AS nb_commandes
  FROM COMMANDE cmd
  JOIN PANIER p ON p.id_panier = cmd.id_panier
  JOIN SITE s   ON s.id_site   = p.id_site
 WHERE cmd.statut = 'CONFIRMEE'
 GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom;

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Meilleur site de chaque mois, APRES ===
SELECT *
  FROM (
    SELECT mois, site, ca_mensuel,
           RANK() OVER (PARTITION BY mois ORDER BY ca_mensuel DESC) AS rang
      FROM MV_CA_SITE_MOIS
  )
 WHERE rang = 1
 ORDER BY mois;

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));

-- Preuve : comparer toutes les lignes de la vue avec le calcul direct.
-- lignes_directes = lignes_vue et differences = 0 : meme resultat.
PROMPT
PROMPT === Verification sur le resultat complet ===
WITH direct AS (
    SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois,
           s.nom AS site,
           SUM(cmd.montant) AS ca_mensuel,
           COUNT(*) AS nb_commandes
      FROM COMMANDE cmd
      JOIN PANIER p ON p.id_panier = cmd.id_panier
      JOIN SITE s   ON s.id_site   = p.id_site
     WHERE cmd.statut = 'CONFIRMEE'
     GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom
)
SELECT (SELECT COUNT(*) FROM direct) AS lignes_directes,
       (SELECT COUNT(*) FROM MV_CA_SITE_MOIS) AS lignes_vue,
       (SELECT COUNT(*) FROM (SELECT * FROM direct MINUS SELECT * FROM MV_CA_SITE_MOIS))
     + (SELECT COUNT(*) FROM (SELECT * FROM MV_CA_SITE_MOIS MINUS SELECT * FROM direct)) AS differences
  FROM DUAL;

PROMPT
PROMPT === Cout d'une actualisation complete ===
EXEC DBMS_MVIEW.REFRESH('MV_CA_SITE_MOIS', 'C')