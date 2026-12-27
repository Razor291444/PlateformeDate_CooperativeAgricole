/*
 * 10_q7_cumul_apres.sql
 * L5, requete lente 2, version corrigee (PR 83) : client ayant cumule le plus de places
 * par panier. Mesure APRES optimisation, sur le resultat complet (sans la limite de 30 lignes).
 * Les places sont additionnees une seule fois, puis MAX(...) OVER garde le plus grand total.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 2 corrigee : meilleur client par panier, APRES ===
SELECT COUNT(*) AS lignes, SUM(total_places) AS places
  FROM (
    SELECT id_panier, id_client_source, total_places
      FROM (
        SELECT id_panier, id_client_source, SUM(nb_places) AS total_places,
               MAX(SUM(nb_places)) OVER (PARTITION BY id_panier) AS max_places
          FROM COMMANDE
         WHERE statut = 'CONFIRMEE'
         GROUP BY id_panier, id_client_source
      )
     WHERE total_places = max_places
  );

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));

-- Preuve : memes paniers, memes clients, memes totaux. Attendu : 0
PROMPT
PROMPT === Verification sur le resultat complet ===
WITH avant AS (
    SELECT agg.id_panier, agg.id_client_source, agg.total_places
      FROM (
        SELECT id_panier, id_client_source, SUM(nb_places) AS total_places
          FROM COMMANDE
         WHERE statut = 'CONFIRMEE'
         GROUP BY id_panier, id_client_source
      ) agg
     WHERE agg.total_places = (
        SELECT MAX(a2.total_places)
          FROM (
            SELECT id_client_source, SUM(nb_places) AS total_places
              FROM COMMANDE
             WHERE statut = 'CONFIRMEE'
               AND id_panier = agg.id_panier
             GROUP BY id_client_source
          ) a2
     )
),
apres AS (
    SELECT id_panier, id_client_source, total_places
      FROM (
        SELECT id_panier, id_client_source, SUM(nb_places) AS total_places,
               MAX(SUM(nb_places)) OVER (PARTITION BY id_panier) AS max_places
          FROM COMMANDE
         WHERE statut = 'CONFIRMEE'
         GROUP BY id_panier, id_client_source
      )
     WHERE total_places = max_places
)
SELECT (SELECT COUNT(*) FROM avant) AS lignes_avant,
       (SELECT COUNT(*) FROM apres) AS lignes_apres,
       (SELECT COUNT(*) FROM (SELECT * FROM avant MINUS SELECT * FROM apres))
     + (SELECT COUNT(*) FROM (SELECT * FROM apres MINUS SELECT * FROM avant)) AS differences
  FROM DUAL;
