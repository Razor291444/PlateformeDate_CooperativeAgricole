/*
 * 09_q7_cumul_avant.sql
 * L5, requete lente 2, version corrigee (PR 83) : client ayant cumule le plus de places
 * par panier. Mesure AVANT optimisation, sur le resultat complet (sans la limite de 30 lignes).
 * Coeur de la requete Q7 de sql/03_queries/10_requetes_metier.sql, sans les libelles.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON
SET TAB OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Sans l'index de la requete 3, cette version depasse six minutes : on s'arrete s'il manque.
DECLARE
  nb NUMBER;
BEGIN
  SELECT COUNT(*) INTO nb FROM USER_INDEXES WHERE index_name = 'IX_CMD_PANIER_STATUT' AND visibility = 'VISIBLE';
  IF nb = 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Index IX_CMD_PANIER_STATUT absent : lancer d''abord 06_places_apres.sql');
  END IF;
END;
/

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 2 corrigee : meilleur client par panier, AVANT ===
SELECT COUNT(*) AS lignes, SUM(total_places) AS places
  FROM (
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
  );

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
