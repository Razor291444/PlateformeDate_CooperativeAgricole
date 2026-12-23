/*
 * C1_C9_controle.sql
 * Les 9 valeurs de contrôle imposées par la prof.
 * À exécuter APRÈS le chargement complet (03_load_target.sql).
 *
 * Définitions (du sujet) :
 *   - Opération VALIDE = ressource existe ET montant >= 0 ET date_commande <= début panier.
 *     → Les 354 commandes rejetées ne sont PAS dans la table COMMANDE.
 *     → Toutes les commandes chargées sont valides par construction.
 *   - SITE d'une commande = site de son panier.
 *   - Même personne = même email après LOWER(TRIM(email)). Pas d'email → 1 personne chacun.
 */

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT
PROMPT ========================================
PROMPT   VALEURS DE CONTRÔLE C1 — C9
PROMPT ========================================

-- ================================================================
-- C1 : Personnes distinctes
-- ================================================================
PROMPT
PROMPT === C1 — Personnes distinctes ===

SELECT COUNT(*) AS C1_personnes_distinctes
  FROM PERSONNE;

-- ================================================================
-- C2 : Opérations non valides, par motif
--      Les rejets ne sont pas en base → on les compte depuis le staging.
-- ================================================================
PROMPT
PROMPT === C2 — Opérations non valides par motif ===

SELECT 'PANIER_INEXISTANT' AS motif, COUNT(*) AS nb
  FROM STG_COMMANDES c
 WHERE NOT EXISTS (SELECT 1 FROM STG_PANIERS p WHERE p.id_panier = c.id_panier)
UNION ALL
SELECT 'MONTANT_NEGATIF', COUNT(*)
  FROM STG_COMMANDES
 WHERE montant < 0
UNION ALL
SELECT 'DATE_APRES_DEBUT', COUNT(*)
  FROM STG_COMMANDES c
  JOIN STG_PANIERS p ON p.id_panier = c.id_panier
 WHERE TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
     > TO_TIMESTAMP(p.debut,          'YYYY-MM-DD HH24:MI:SS');

PROMPT
PROMPT C2 total (union des 3 motifs) :
SELECT COUNT(*) AS C2_total_non_valides
  FROM (
    SELECT id_commande FROM STG_COMMANDES c
     WHERE NOT EXISTS (SELECT 1 FROM STG_PANIERS p WHERE p.id_panier = c.id_panier)
    UNION
    SELECT id_commande FROM STG_COMMANDES
     WHERE montant < 0
    UNION
    SELECT c.id_commande FROM STG_COMMANDES c
      JOIN STG_PANIERS p ON p.id_panier = c.id_panier
     WHERE c.date_commande > p.debut
  );

-- ================================================================
-- C3 : Opérations valides confirmées
-- ================================================================
PROMPT
PROMPT === C3 — Opérations valides confirmées ===

SELECT COUNT(*) AS C3_valides_confirmees
  FROM COMMANDE
 WHERE statut = 'CONFIRMEE';

-- ================================================================
-- C4 : Jour avec le plus d'opérations valides + nombre
-- ================================================================
PROMPT
PROMPT === C4 — Jour avec le plus d opérations valides ===

SELECT jour, nb_operations AS C4_nb
  FROM (
    SELECT TRUNC(date_commande) AS jour,
           COUNT(*)             AS nb_operations
      FROM COMMANDE
     GROUP BY TRUNC(date_commande)
     ORDER BY nb_operations DESC
  )
 WHERE ROWNUM = 1;

-- ================================================================
-- C5 : CA par site (somme montants des valides confirmées)
-- ================================================================
PROMPT
PROMPT === C5 — Chiffre d affaires par site ===

SELECT s.id_site,
       s.nom,
       NVL(SUM(cmd.montant), 0) AS C5_ca
  FROM SITE s
  LEFT JOIN PANIER p   ON p.id_site = s.id_site
  LEFT JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
                         AND cmd.statut = 'CONFIRMEE'
 GROUP BY s.id_site, s.nom
 ORDER BY s.id_site;

-- ================================================================
-- C6 : Personnes avec opérations valides sur >= 2 sites
-- ================================================================
PROMPT
PROMPT === C6 — Personnes multi-sites ===

SELECT COUNT(*) AS C6_personnes_multi_sites
  FROM (
    SELECT cs.id_personne
      FROM COMMANDE cmd
      JOIN CLIENT_SOURCE cs ON cs.id_client_source = cmd.id_client_source
      JOIN PANIER p         ON p.id_panier = cmd.id_panier
     GROUP BY cs.id_personne
    HAVING COUNT(DISTINCT p.id_site) >= 2
  );

-- ================================================================
-- C7 : Ressources en sur-réservation (places confirmées > capacité)
-- ================================================================
PROMPT
PROMPT === C7 — Paniers en sur-réservation ===

SELECT COUNT(*) AS C7_paniers_surbook
  FROM (
    SELECT p.id_panier,
           p.capacite,
           SUM(cmd.nb_places) AS places_confirmees
      FROM PANIER p
      JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
                       AND cmd.statut = 'CONFIRMEE'
     GROUP BY p.id_panier, p.capacite
    HAVING SUM(cmd.nb_places) > p.capacite
  );

PROMPT
PROMPT C7 Detail des paniers en sur-reservation :
SELECT p.id_panier,
       p.capacite,
       SUM(cmd.nb_places) AS places_confirmees,
       SUM(cmd.nb_places) - p.capacite AS depassement
  FROM PANIER p
  JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
                   AND cmd.statut = 'CONFIRMEE'
 GROUP BY p.id_panier, p.capacite
HAVING SUM(cmd.nb_places) > p.capacite
 ORDER BY depassement DESC;

-- ================================================================
-- C8 : Opérations groupées dont les commandes engagent >= 2 sites
-- ================================================================
PROMPT
PROMPT === C8 — Groupes multi-sites ===

SELECT COUNT(*) AS C8_groupes_multi_sites
  FROM (
    SELECT cmd.id_groupe
      FROM COMMANDE cmd
      JOIN PANIER p ON p.id_panier = cmd.id_panier
     WHERE cmd.id_groupe IS NOT NULL
     GROUP BY cmd.id_groupe
    HAVING COUNT(DISTINCT p.id_site) >= 2
  );

-- ================================================================
-- C9 : Places confirmées par catégorie
-- ================================================================
PROMPT
PROMPT === C9 — Places confirmées par catégorie ===

SELECT p.categorie,
       SUM(cmd.nb_places) AS C9_places_confirmees
  FROM COMMANDE cmd
  JOIN PANIER p ON p.id_panier = cmd.id_panier
 WHERE cmd.statut = 'CONFIRMEE'
 GROUP BY p.categorie
 ORDER BY p.categorie;

PROMPT
PROMPT ========================================
PROMPT   RÉSUMÉ C1–C9
PROMPT ========================================
