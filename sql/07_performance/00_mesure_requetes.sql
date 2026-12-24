/*
 Mesure des 10 requetes metier et le controle des places d'un panier. On comparer les requetes, puis choisir celles a optimiser.
 * Le resume des rejets, qui dure plusieurs minutes, est mesure a part.
 * Pre-requis : GRANT SELECT_CATALOG_ROLE TO COOP; (compte administrateur)
 */

-- 1. Executer les requetes sans afficher leurs resultats
SET TERMOUT OFF
@@../03_queries/10_requetes_metier.sql

SELECT NVL(SUM(nb_places), 0) AS places_reservees
  FROM COMMANDE
 WHERE id_panier = 1000
   AND statut = 'CONFIRMEE';

SET ECHO OFF
SET FEEDBACK OFF
SET LINESIZE 120
SET PAGESIZE 100
SET TERMOUT ON

-- 2. Lire dans V$SQL ce qu'Oracle a note pour chacune.
--    "repere" est un morceau de texte present dans une seule requete.
COLUMN requete FORMAT A35
COLUMN duree_ms FORMAT 999990.0
COLUMN blocs_lus FORMAT 99999990
COLUMN lignes FORMAT 999990

WITH reperes AS (
    SELECT 1 AS num, 'Q1 paniers sans commande' AS requete, 'cmd.id_commande IS NULL' AS repere FROM DUAL UNION ALL
    SELECT 2, 'Q2 CA moyen par categorie', 'ca_moyen_par_panier' FROM DUAL UNION ALL
    SELECT 3, 'Q3 CA par site', 'ca_confirme' FROM DUAL UNION ALL
    SELECT 4, 'Q4 clients au-dessus de la moyenne', 'avg_site' FROM DUAL UNION ALL
    SELECT 5, 'Q5 taux d''annulation par site', 'pct_annulation' FROM DUAL UNION ALL
    SELECT 6, 'Q6 toutes les categories', 'nb_categories' FROM DUAL UNION ALL
    SELECT 7, 'Q7 meilleur client par panier', 'MAX(c2.nb_places)' FROM DUAL UNION ALL
    SELECT 8, 'Q8 rang des sites par mois', 'ca_mensuel' FROM DUAL UNION ALL
    SELECT 9, 'Q9 moyenne glissante 7 jours', 'ca_moy_glissante_7j' FROM DUAL UNION ALL
    SELECT 10, 'Q10 top 5 clients par site', 'rang_site' FROM DUAL UNION ALL
    SELECT 11, 'Controle des places d''un panier', 'places_reservees' FROM DUAL
),
mesures AS (
    SELECT sql_fulltext, executions, elapsed_time, buffer_gets, rows_processed
      FROM V$SQL
     WHERE parsing_schema_name = USER
       AND command_type = 3
       AND executions > 0
       AND sql_fulltext NOT LIKE '%reperes%'
)
SELECT r.requete,
       SUM(m.elapsed_time) / SUM(m.executions) / 1000 AS duree_ms,
       SUM(m.buffer_gets) / SUM(m.executions)         AS blocs_lus,
       SUM(m.rows_processed) / SUM(m.executions)      AS lignes,
       SUM(m.executions)                              AS nb_executions
  FROM reperes r
  LEFT JOIN mesures m ON m.sql_fulltext LIKE '%' || r.repere || '%'
 GROUP BY r.num, r.requete
 ORDER BY blocs_lus DESC NULLS LAST;