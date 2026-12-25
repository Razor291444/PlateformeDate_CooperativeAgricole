/*
 * export_nosql.sql
 * Génère les exports pour les moteurs NoSQL (MongoDB + autre).
 * Exécuter depuis sqlplus : @data/exports/export_nosql.sql
 *
 * Produit :
 *   - mongodb/commandes_denormalized.json  (1 doc JSON par commande, ~370K lignes)
 *   - mongodb/clients_avec_commandes.json  (1 doc JSON par personne, ~20K lignes)
 *   - par_site/commandes_site_angers.csv   (commandes du site Angers)
 *   - par_site/commandes_site_laval.csv    (commandes du site Laval)
 *   - par_site/commandes_site_lemans.csv   (commandes du site Le Mans)
 *
 * Usage MongoDB :
 *   mongoimport --db coop --collection commandes --file data/exports/mongodb/commandes_denormalized.json
 *   mongoimport --db coop --collection clients   --file data/exports/mongodb/clients_avec_commandes.json
 *
 * Les chemins SPOOL sont relatifs a la racine du projet.
 * Executer depuis la racine : sqlplus coop/coop123@XE @data/exports/export_nosql.sql
 */

SET ECHO OFF
SET FEEDBACK OFF
SET HEADING OFF
SET PAGESIZE 0
SET LINESIZE 4000
SET TRIMSPOOL ON
SET LONG 100000

-- ================================================================
-- 1. Commandes dénormalisées (MongoDB - collection principale)
--    Document = commande + client + panier + site embarqués
--    Clés de sharding candidates : site.id_site, panier.categorie, date_commande
-- ================================================================

SPOOL data/exports/mongodb/commandes_denormalized.json

SELECT '{'
    || '"id_commande":' || cmd.id_commande || ','
    || '"date_commande":"' || TO_CHAR(cmd.date_commande, 'YYYY-MM-DD"T"HH24:MI:SS') || '",'
    || '"nb_places":' || cmd.nb_places || ','
    || '"montant":' || cmd.montant || ','
    || '"statut":"' || cmd.statut || '",'
    || '"id_groupe":' || NVL(TO_CHAR(cmd.id_groupe), 'null') || ','
    || '"client":{'
        || '"id_client_source":' || cs.id_client_source || ','
        || '"nom":"' || REPLACE(cs.nom_source, '"', '\"') || '",'
        || '"prenom":"' || REPLACE(cs.prenom_source, '"', '\"') || '",'
        || '"email":' || CASE WHEN cs.email_source IS NOT NULL THEN '"' || cs.email_source || '"' ELSE 'null' END || ','
        || '"ville":' || CASE WHEN cs.ville_source IS NOT NULL THEN '"' || REPLACE(cs.ville_source, '"', '\"') || '"' ELSE 'null' END
    || '},'
    || '"panier":{'
        || '"id_panier":' || p.id_panier || ','
        || '"libelle":"' || REPLACE(p.libelle, '"', '\"') || '",'
        || '"categorie":"' || p.categorie || '",'
        || '"debut":"' || TO_CHAR(p.debut, 'YYYY-MM-DD"T"HH24:MI:SS') || '",'
        || '"duree_minutes":' || p.duree_minutes || ','
        || '"capacite":' || p.capacite || ','
        || '"prix_unitaire":' || p.prix_unitaire
    || '},'
    || '"site":{'
        || '"id_site":' || s.id_site || ','
        || '"nom":"' || REPLACE(s.nom, '"', '\"') || '",'
        || '"ville":"' || s.ville || '",'
        || '"role":"' || s.role || '"'
    || '}'
    || '}'
  FROM COMMANDE cmd
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = cmd.id_client_source
  JOIN PANIER p         ON p.id_panier = cmd.id_panier
  JOIN SITE s           ON s.id_site = p.id_site
 ORDER BY cmd.id_commande;

SPOOL OFF

-- ================================================================
-- 2. Clients avec statistiques (MongoDB - collection secondaire)
-- ================================================================

SPOOL data/exports/mongodb/clients_avec_commandes.json

SELECT '{'
    || '"id_personne":' || per.id_personne || ','
    || '"email":' || CASE WHEN per.courriel_normalise IS NOT NULL THEN '"' || per.courriel_normalise || '"' ELSE 'null' END || ','
    || '"nb_commandes":' || COUNT(cmd.id_commande) || ','
    || '"montant_total":' || NVL(SUM(cmd.montant), 0) || ','
    || '"nb_sites":' || COUNT(DISTINCT p.id_site) || ','
    || '"nb_categories":' || COUNT(DISTINCT p.categorie)
    || '}'
  FROM PERSONNE per
  JOIN CLIENT_SOURCE cs ON cs.id_personne = per.id_personne
  LEFT JOIN COMMANDE cmd ON cmd.id_client_source = cs.id_client_source
  LEFT JOIN PANIER p ON p.id_panier = cmd.id_panier
 GROUP BY per.id_personne, per.courriel_normalise
 ORDER BY per.id_personne;

SPOOL OFF

-- ================================================================
-- 3. Commandes par site (fragmentation — pour D4)
-- ================================================================

SPOOL data/exports/par_site/commandes_site_angers.csv
SELECT 'id_commande,id_client_source,id_panier,id_groupe,date_commande,nb_places,montant,statut' FROM DUAL;
SELECT cmd.id_commande || ',' || cmd.id_client_source || ',' || cmd.id_panier || ','
    || NVL(TO_CHAR(cmd.id_groupe), '') || ','
    || TO_CHAR(cmd.date_commande, 'YYYY-MM-DD HH24:MI:SS') || ','
    || cmd.nb_places || ',' || cmd.montant || ',' || cmd.statut
  FROM COMMANDE cmd JOIN PANIER p ON p.id_panier = cmd.id_panier WHERE p.id_site = 2 ORDER BY cmd.id_commande;
SPOOL OFF

SPOOL data/exports/par_site/commandes_site_laval.csv
SELECT 'id_commande,id_client_source,id_panier,id_groupe,date_commande,nb_places,montant,statut' FROM DUAL;
SELECT cmd.id_commande || ',' || cmd.id_client_source || ',' || cmd.id_panier || ','
    || NVL(TO_CHAR(cmd.id_groupe), '') || ','
    || TO_CHAR(cmd.date_commande, 'YYYY-MM-DD HH24:MI:SS') || ','
    || cmd.nb_places || ',' || cmd.montant || ',' || cmd.statut
  FROM COMMANDE cmd JOIN PANIER p ON p.id_panier = cmd.id_panier WHERE p.id_site = 3 ORDER BY cmd.id_commande;
SPOOL OFF

SPOOL data/exports/par_site/commandes_site_lemans.csv
SELECT 'id_commande,id_client_source,id_panier,id_groupe,date_commande,nb_places,montant,statut' FROM DUAL;
SELECT cmd.id_commande || ',' || cmd.id_client_source || ',' || cmd.id_panier || ','
    || NVL(TO_CHAR(cmd.id_groupe), '') || ','
    || TO_CHAR(cmd.date_commande, 'YYYY-MM-DD HH24:MI:SS') || ','
    || cmd.nb_places || ',' || cmd.montant || ',' || cmd.statut
  FROM COMMANDE cmd JOIN PANIER p ON p.id_panier = cmd.id_panier WHERE p.id_site = 4 ORDER BY cmd.id_commande;
SPOOL OFF

PROMPT Exports NoSQL terminés.
EXIT;
