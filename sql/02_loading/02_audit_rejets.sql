/*
 * 02_audit_rejets.sql
 * Audit des données staging et génération du rapport de rejets.
 * À exécuter APRÈS le chargement des CSV dans les tables STG_*.
 *
 * Ce script ne modifie rien : il produit des comptages et peut
 * exporter (SPOOL) les commandes rejetées vers un fichier CSV.
 */

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT
PROMPT ========================================
PROMPT   AUDIT DES DONNÉES DE STAGING
PROMPT ========================================

PROMPT
PROMPT --- Comptages bruts ---
SELECT 'STG_FERMES'    AS source, COUNT(*) AS lignes FROM STG_FERMES    UNION ALL
SELECT 'STG_CLIENTS',              COUNT(*)          FROM STG_CLIENTS   UNION ALL
SELECT 'STG_PANIERS',              COUNT(*)          FROM STG_PANIERS   UNION ALL
SELECT 'STG_COMMANDES',            COUNT(*)          FROM STG_COMMANDES;

PROMPT
PROMPT --- Fermes : répartition des rôles ---
SELECT role, COUNT(*) AS nb FROM STG_FERMES GROUP BY role;

PROMPT
PROMPT --- Clients : emails vides ---
SELECT COUNT(*) AS clients_sans_email
  FROM STG_CLIENTS
 WHERE TRIM(email) IS NULL;

PROMPT
PROMPT --- Clients : doublons email (LOWER TRIM) ---
SELECT COUNT(*) AS nb_emails_en_doublon
  FROM (
    SELECT LOWER(TRIM(email)) AS em
      FROM STG_CLIENTS
     WHERE TRIM(email) IS NOT NULL
     GROUP BY LOWER(TRIM(email))
    HAVING COUNT(*) > 1
  );

PROMPT
PROMPT --- Commandes : montants négatifs ---
SELECT COUNT(*) AS montants_negatifs
  FROM STG_COMMANDES
 WHERE montant < 0;

PROMPT
PROMPT --- Commandes : panier inexistant ---
SELECT COUNT(*) AS panier_inexistant
  FROM STG_COMMANDES c
 WHERE NOT EXISTS (
    SELECT 1 FROM STG_PANIERS p WHERE p.id_panier = c.id_panier
 );

PROMPT
PROMPT --- Commandes : date_commande > début panier ---
SELECT COUNT(*) AS date_apres_debut
  FROM STG_COMMANDES c
  JOIN STG_PANIERS p ON p.id_panier = c.id_panier
 WHERE TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
     > TO_TIMESTAMP(p.debut,          'YYYY-MM-DD HH24:MI:SS');

PROMPT
PROMPT --- Commandes : client inexistant ---
SELECT COUNT(*) AS client_inexistant
  FROM STG_COMMANDES c
 WHERE NOT EXISTS (
    SELECT 1 FROM STG_CLIENTS cl WHERE cl.id_client = c.id_client
 );

PROMPT
PROMPT --- Résumé des rejets (union sans doublon) ---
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
PROMPT --- Commandes valides ---
SELECT COUNT(*) AS total_commandes_valides
  FROM STG_COMMANDES c
 WHERE montant >= 0
   AND EXISTS (SELECT 1 FROM STG_PANIERS p WHERE p.id_panier = c.id_panier)
   AND NOT EXISTS (
        SELECT 1 FROM STG_PANIERS p
         WHERE p.id_panier = c.id_panier
           AND TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
             > TO_TIMESTAMP(p.debut,          'YYYY-MM-DD HH24:MI:SS')
   );

PROMPT
PROMPT === Audit terminé ===
