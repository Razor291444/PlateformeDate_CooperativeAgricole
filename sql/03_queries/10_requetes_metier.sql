/*
 * 10_requetes_metier.sql
 * 10 requêtes métier pour le livrable L2.
 *
 * Techniques imposées (au moins 1 de chaque) :
 *   ✓ Jointure externe (LEFT JOIN)       → Q1, Q3
 *   ✓ HAVING                             → Q2, Q5
 *   ✓ Sous-requête corrélée              → Q4, Q7
 *   ✓ Division relationnelle             → Q6
 *   ✓ Fenêtrage (OVER / analytic)        → Q8, Q9, Q10
 */

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100

-- ================================================================
-- Q1. Paniers sans aucune commande (JOINTURE EXTERNE)
-- Quels paniers n'ont attiré aucun client ? Utile pour retirer
-- les offres non performantes.
-- ================================================================
PROMPT
PROMPT === Q1 — Paniers sans commande (LEFT JOIN) ===

SELECT p.id_panier, p.libelle, p.categorie, s.nom AS site
  FROM PANIER p
  JOIN SITE s ON s.id_site = p.id_site
  LEFT JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
 WHERE cmd.id_commande IS NULL
 ORDER BY p.id_panier;

-- ================================================================
-- Q2. Catégories avec un CA moyen par panier > 500 € (HAVING)
-- Quelles catégories génèrent le plus de revenus par panier ?
-- ================================================================
PROMPT
PROMPT === Q2 — Catégories à CA moyen par panier > 870 € (HAVING) ===

SELECT p.categorie,
       COUNT(DISTINCT p.id_panier) AS nb_paniers,
       SUM(cmd.montant)            AS ca_total,
       ROUND(SUM(cmd.montant) / COUNT(DISTINCT p.id_panier), 2) AS ca_moyen_par_panier
  FROM PANIER p
  JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
                   AND cmd.statut = 'CONFIRMEE'
 GROUP BY p.categorie
HAVING SUM(cmd.montant) / COUNT(DISTINCT p.id_panier) > 870
 ORDER BY ca_moyen_par_panier DESC;

-- ================================================================
-- Q3. Chiffre d'affaires par site, y compris le siège à 0 (JOINTURE EXTERNE)
-- Vue complète du CA, même pour les sites sans ventes.
-- ================================================================
PROMPT
PROMPT === Q3 — CA par site avec siège à 0 (LEFT JOIN) ===

SELECT s.id_site,
       s.nom,
       s.role,
       NVL(SUM(cmd.montant), 0) AS ca_confirme
  FROM SITE s
  LEFT JOIN PANIER p   ON p.id_site = s.id_site
  LEFT JOIN COMMANDE cmd ON cmd.id_panier = p.id_panier
                         AND cmd.statut = 'CONFIRMEE'
 GROUP BY s.id_site, s.nom, s.role
 ORDER BY ca_confirme DESC;

-- ================================================================
-- Q4. Clients dont chaque commande a un montant supérieur à la
--     moyenne de leur site (SOUS-REQUÊTE CORRÉLÉE)
-- Clients « premium » : toutes leurs commandes dépassent la
-- moyenne du site de la commande.
-- ================================================================
PROMPT
PROMPT === Q4 — Clients toujours au-dessus de la moyenne du site (corrélée) ===

WITH avg_site AS (
    SELECT p.id_site,
           AVG(c.montant) AS montant_moyen
      FROM COMMANDE c
      JOIN PANIER p ON p.id_panier = c.id_panier
     WHERE c.statut = 'CONFIRMEE'
     GROUP BY p.id_site
),
cmd_vs_avg AS (
    SELECT c.id_client_source,
           CASE WHEN c.montant > a.montant_moyen THEN 1 ELSE 0 END AS above
      FROM COMMANDE c
      JOIN PANIER p ON p.id_panier = c.id_panier
      JOIN avg_site a ON a.id_site = p.id_site
)
SELECT * FROM (
SELECT cs.id_client_source,
       cs.nom_source,
       cs.prenom_source,
       v.nb_cmd AS nb_commandes
  FROM (
    SELECT id_client_source, COUNT(*) AS nb_cmd
      FROM cmd_vs_avg
     GROUP BY id_client_source
    HAVING MIN(above) = 1
  ) v
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = v.id_client_source
 ORDER BY v.nb_cmd DESC
) WHERE ROWNUM <= 20;

-- ================================================================
-- Q5. Sites où le taux d'annulation dépasse 10 % (HAVING)
-- Identification des sites avec un problème de fidélisation.
-- ================================================================
PROMPT
PROMPT === Q5 — Sites à taux d annulation > 10 % (HAVING) ===

SELECT s.id_site,
       s.nom,
       COUNT(*)                                    AS total_commandes,
       SUM(CASE WHEN cmd.statut = 'ANNULEE' THEN 1 ELSE 0 END) AS annulees,
       ROUND(100.0 * SUM(CASE WHEN cmd.statut = 'ANNULEE' THEN 1 ELSE 0 END)
             / COUNT(*), 2) AS pct_annulation
  FROM COMMANDE cmd
  JOIN PANIER p ON p.id_panier = cmd.id_panier
  JOIN SITE s   ON s.id_site   = p.id_site
 GROUP BY s.id_site, s.nom
HAVING SUM(CASE WHEN cmd.statut = 'ANNULEE' THEN 1 ELSE 0 END) * 100.0
       / COUNT(*) > 10
 ORDER BY pct_annulation DESC;

-- ================================================================
-- Q6. Personnes ayant commandé dans TOUTES les catégories
--     (DIVISION RELATIONNELLE)
-- Clients les plus diversifiés dans leurs achats.
-- ================================================================
PROMPT
PROMPT === Q6 — Personnes dans toutes les catégories (division) ===

SELECT * FROM (
SELECT per.id_personne,
       per.courriel_normalise,
       COUNT(DISTINCT p.categorie) AS nb_categories
  FROM PERSONNE per
  JOIN CLIENT_SOURCE cs ON cs.id_personne = per.id_personne
  JOIN COMMANDE cmd     ON cmd.id_client_source = cs.id_client_source
  JOIN PANIER p         ON p.id_panier = cmd.id_panier
 GROUP BY per.id_personne, per.courriel_normalise
HAVING COUNT(DISTINCT p.categorie) = (
    SELECT COUNT(DISTINCT categorie) FROM PANIER
)
 ORDER BY per.id_personne
) WHERE ROWNUM <= 20;

-- ================================================================
-- Q7. Pour chaque panier, le client ayant réservé le plus de places
--     cumulées (SOUS-REQUÊTE CORRÉLÉE)
-- On agrège d'abord les places par (client, panier) puis on
-- recherche le client dont le cumul est maximal pour ce panier.
-- ================================================================
PROMPT
PROMPT === Q7 — Meilleur client par panier (corrélée) ===

SELECT * FROM (
SELECT agg.id_panier,
       p.libelle,
       agg.id_client_source,
       cs.nom_source,
       agg.total_places
  FROM (
    SELECT id_panier, id_client_source, SUM(nb_places) AS total_places
      FROM COMMANDE
     WHERE statut = 'CONFIRMEE'
     GROUP BY id_panier, id_client_source
  ) agg
  JOIN PANIER p         ON p.id_panier = agg.id_panier
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = agg.id_client_source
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
 ORDER BY agg.id_panier
) WHERE ROWNUM <= 30;

-- ================================================================
-- Q8. Classement des sites par CA mensuel avec rang (FENÊTRAGE)
-- Évolution mois par mois de la performance relative des sites.
-- ================================================================
PROMPT
PROMPT === Q8 — Rang des sites par mois (fenêtrage) ===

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

-- ================================================================
-- Q9. Moyenne glissante du CA journalier sur 7 jours (FENÊTRAGE)
-- Lissage pour identifier les tendances de trafic.
-- ================================================================
PROMPT
PROMPT === Q9 — Moyenne glissante 7 jours du CA (fenêtrage) ===

SELECT jour,
       ca_jour,
       ROUND(AVG(ca_jour) OVER (
           ORDER BY jour
           ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
       ), 2) AS ca_moy_glissante_7j
  FROM (
    SELECT TRUNC(cmd.date_commande) AS jour,
           SUM(cmd.montant)         AS ca_jour
      FROM COMMANDE cmd
     WHERE cmd.statut = 'CONFIRMEE'
     GROUP BY TRUNC(cmd.date_commande)
  )
 ORDER BY jour;

-- ================================================================
-- Q10. Top 5 clients par site, classés par montant cumulé (FENÊTRAGE)
-- Les meilleurs clients de chaque site, pour le programme de fidélité.
-- ================================================================
PROMPT
PROMPT === Q10 — Top 5 clients par site (fenêtrage) ===

SELECT *
  FROM (
    SELECT s.nom AS site,
           per.courriel_normalise,
           cs.nom_source || ' ' || cs.prenom_source AS client,
           SUM(cmd.montant) AS montant_cumule,
           ROW_NUMBER() OVER (
               PARTITION BY s.id_site
               ORDER BY SUM(cmd.montant) DESC
           ) AS rang_site
      FROM COMMANDE cmd
      JOIN PANIER p         ON p.id_panier = cmd.id_panier
      JOIN SITE s           ON s.id_site   = p.id_site
      JOIN CLIENT_SOURCE cs ON cs.id_client_source = cmd.id_client_source
      JOIN PERSONNE per     ON per.id_personne = cs.id_personne
     WHERE cmd.statut = 'CONFIRMEE'
     GROUP BY s.id_site, s.nom, per.courriel_normalise,
              cs.nom_source, cs.prenom_source
  )
 WHERE rang_site <= 5
 ORDER BY site, rang_site;

PROMPT
PROMPT === 10 requêtes métier terminées ===
