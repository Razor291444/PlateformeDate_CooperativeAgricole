/*
 * 01_rejets_avant.sql
 * L5, requete lente 1 : resume des rejets, mesure AVANT optimisation.
 * Requete reprise telle quelle de sql/02_loading/02_audit_rejets.sql.
 * Pre-requis : GRANT SELECT_CATALOG_ROLE TO COOP; (compte administrateur)
 * Duree : plusieurs minutes. Ce script ne modifie aucune donnee.
 */

SET LINESIZE 200
SET PAGESIZE 200
SET SERVEROUTPUT OFF
SET TIMING ON

-- Demander a Oracle de noter le travail reel de chaque etape du plan
ALTER SESSION SET STATISTICS_LEVEL = ALL;

PROMPT
PROMPT === Requete 1 : resume des rejets, AVANT ===
SELECT COUNT(*) AS total_commandes_rejetees
  FROM STG_COMMANDES c
 WHERE montant < 0
    OR NOT EXISTS (SELECT 1 FROM STG_PANIERS p WHERE p.id_panier = c.id_panier)
    OR EXISTS (
        SELECT 1 FROM STG_PANIERS p
         WHERE p.id_panier = c.id_panier
           AND TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
             > TO_TIMESTAMP(p.debut,          'YYYY-MM-DD HH24:MI:SS')
    );

PROMPT
PROMPT === Plan d'execution reel ===
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));