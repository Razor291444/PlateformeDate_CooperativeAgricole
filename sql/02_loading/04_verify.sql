/*
 * 04_verify.sql
 * Vérifications post-chargement : comptages, intégrité FK, cohérence.
 */

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON SIZE UNLIMITED

PROMPT
PROMPT ========================================
PROMPT   VÉRIFICATION POST-CHARGEMENT
PROMPT ========================================

-- 1. Comptages attendus
PROMPT
PROMPT --- 1. Comptages par table ---
SELECT 'SITE'           AS table_name, COUNT(*) AS nb, 4      AS attendu FROM SITE          UNION ALL
SELECT 'PERSONNE',                     COUNT(*),       20472             FROM PERSONNE      UNION ALL
SELECT 'CLIENT_SOURCE',                COUNT(*),       20537             FROM CLIENT_SOURCE UNION ALL
SELECT 'PANIER',                       COUNT(*),       22857             FROM PANIER        UNION ALL
SELECT 'GROUPE',                       COUNT(*),       NULL              FROM GROUPE        UNION ALL
SELECT 'COMMANDE',                     COUNT(*),       369745            FROM COMMANDE;

-- 2. Orphelins FK
PROMPT
PROMPT --- 2. Orphelins CLIENT_SOURCE → PERSONNE ---
SELECT COUNT(*) AS orphelins_cs_personne
  FROM CLIENT_SOURCE cs
 WHERE NOT EXISTS (SELECT 1 FROM PERSONNE p WHERE p.id_personne = cs.id_personne);

PROMPT --- 2. Orphelins CLIENT_SOURCE → SITE ---
SELECT COUNT(*) AS orphelins_cs_site
  FROM CLIENT_SOURCE cs
 WHERE NOT EXISTS (SELECT 1 FROM SITE s WHERE s.id_site = cs.id_site_origine);

PROMPT --- 2. Orphelins COMMANDE → CLIENT_SOURCE ---
SELECT COUNT(*) AS orphelins_cmd_client
  FROM COMMANDE cmd
 WHERE NOT EXISTS (SELECT 1 FROM CLIENT_SOURCE cs WHERE cs.id_client_source = cmd.id_client_source);

PROMPT --- 2. Orphelins COMMANDE → PANIER ---
SELECT COUNT(*) AS orphelins_cmd_panier
  FROM COMMANDE cmd
 WHERE NOT EXISTS (SELECT 1 FROM PANIER p WHERE p.id_panier = cmd.id_panier);

PROMPT --- 2. Orphelins COMMANDE → GROUPE ---
SELECT COUNT(*) AS orphelins_cmd_groupe
  FROM COMMANDE cmd
 WHERE cmd.id_groupe IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM GROUPE g WHERE g.id_groupe = cmd.id_groupe);

-- 3. Vérification PERSONNE : unicité email
PROMPT
PROMPT --- 3. Doublons email dans PERSONNE (devrait être 0) ---
SELECT COUNT(*) AS doublons_email
  FROM (
    SELECT courriel_normalise
      FROM PERSONNE
     WHERE courriel_normalise IS NOT NULL
     GROUP BY courriel_normalise
    HAVING COUNT(*) > 1
  );

-- 4. Vérification montants
PROMPT
PROMPT --- 4. Montants négatifs dans COMMANDE (devrait être 0) ---
SELECT COUNT(*) AS montants_negatifs FROM COMMANDE WHERE montant < 0;

-- 5. Statuts
PROMPT
PROMPT --- 5. Répartition des statuts ---
SELECT statut, COUNT(*) AS nb FROM COMMANDE GROUP BY statut;

-- 6. Rôles SITE
PROMPT
PROMPT --- 6. Rôles SITE ---
SELECT role, COUNT(*) AS nb FROM SITE GROUP BY role;

PROMPT
PROMPT === Vérification terminée ===
