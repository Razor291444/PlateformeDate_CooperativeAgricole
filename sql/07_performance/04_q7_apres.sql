/*
 * 04_q7_apres.sql
 * L5, requete lente 2 : meilleur client par panier, mesure APRES optimisation.
 * La sous-requete est remplacee par MAX(...) OVER (PARTITION BY id_panier) :
 * COMMANDE n'est plus lue qu'une fois et n'est plus croisee avec elle-meme.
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
PROMPT === Requete 2 : meilleur client par panier, APRES ===
SELECT * FROM (
SELECT t.id_panier,
       p.libelle,
       t.id_client_source,
       cs.nom_source,
       t.nb_places
  FROM (
    SELECT id_panier, id_client_source, nb_places,
           MAX(nb_places) OVER (PARTITION BY id_panier) AS max_places
      FROM COMMANDE
     WHERE statut = 'CONFIRMEE'
  ) t
  JOIN PANIER p         ON p.id_panier = t.id_panier
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = t.id_client_source
 WHERE t.nb_places = t.max_places
 ORDER BY t.id_panier
) WHERE ROWNUM <= 30;

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));

-- Preuve : comparer TOUTES les commandes retenues, sans la limite de 30.
-- lignes_avant = lignes_apres et differences = 0 : meme resultat.
PROMPT
PROMPT === Verification sur le resultat complet ===
WITH avant AS (
    SELECT cmd.id_commande
      FROM COMMANDE cmd
     WHERE cmd.statut = 'CONFIRMEE'
       AND cmd.nb_places = (
           SELECT MAX(c2.nb_places)
             FROM COMMANDE c2
            WHERE c2.id_panier = cmd.id_panier
              AND c2.statut = 'CONFIRMEE')
),
apres AS (
    SELECT id_commande
      FROM (SELECT id_commande, nb_places,
                   MAX(nb_places) OVER (PARTITION BY id_panier) AS max_places
              FROM COMMANDE
             WHERE statut = 'CONFIRMEE')
     WHERE nb_places = max_places
)
SELECT (SELECT COUNT(*) FROM avant) AS lignes_avant,
       (SELECT COUNT(*) FROM apres) AS lignes_apres,
       (SELECT COUNT(*) FROM (SELECT id_commande FROM avant MINUS SELECT id_commande FROM apres))
     + (SELECT COUNT(*) FROM (SELECT id_commande FROM apres MINUS SELECT id_commande FROM avant)) AS differences
  FROM DUAL;