/*
 * a5_01_creer_vue_plate.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : relation a plat. Une ligne par commande chargee (grain : id_commande).
 *
 * Tables de Ruben (01_schema_oracle.sql), donnees chargees par les scripts de Yasmine :
 * les 354 commandes rejetees au chargement n'y sont donc pas.
 *
 * Jointures internes sans perte : chaque cle etrangere suivie est NOT NULL.
 * id_groupe, facultatif, est lu dans COMMANDE : joindre GROUPE n'apporterait aucune
 * colonne et retirerait les commandes sans groupe.
 * SITE est lu deux fois : client_site_* (origine du client) et panier_site_*
 * (site du panier, donc de la commande).
 *
 *   @a5_01_creer_vue_plate.sql <JETON>      apres a5_00_demarrer.sql
 *
 * Vue de demonstration : elle contient des donnees personnelles. Aucun GRANT.
 * Sans rapport avec MV_CA_SITE_MOIS (A6), qui est un agregat.
 */
SET LINESIZE 160 TAB OFF FEEDBACK ON
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE JETON = '&1'

@@a5_inscrire.sql AVANT V_A5_COMMANDE_PLATE VIEW
CREATE VIEW V_A5_COMMANDE_PLATE AS
SELECT -- commande
       o.id_commande,
       o.date_commande            AS commande_date,
       o.nb_places                AS commande_nb_places,
       o.montant                  AS commande_montant,
       o.statut                   AS commande_statut,
       o.id_groupe,
       -- client source, tel que charge
       o.id_client_source,
       c.nom_source               AS client_nom,
       c.prenom_source            AS client_prenom,
       c.email_source             AS client_email_source,
       c.telephone_source         AS client_telephone,
       c.ville_source             AS client_ville,
       c.date_inscription_source  AS client_date_inscription,
       -- personne dedupliquee
       c.id_personne,
       e.courriel_normalise       AS personne_courriel_normalise,
       -- site d'origine du client
       c.id_site_origine          AS client_site_id,
       sc.nom                     AS client_site_nom,
       sc.ville                   AS client_site_ville,
       sc.role                    AS client_site_role,
       -- panier
       o.id_panier,
       p.libelle                  AS panier_libelle,
       p.categorie                AS panier_categorie,
       p.debut                    AS panier_debut,
       p.duree_minutes            AS panier_duree_minutes,
       p.capacite                 AS panier_capacite,
       p.prix_unitaire            AS panier_prix_unitaire,
       -- site du panier
       p.id_site                  AS panier_site_id,
       sp.nom                     AS panier_site_nom,
       sp.ville                   AS panier_site_ville,
       sp.role                    AS panier_site_role
  FROM COMMANDE o
  JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
  JOIN PERSONNE e      ON e.id_personne      = c.id_personne
  JOIN SITE sc         ON sc.id_site         = c.id_site_origine
  JOIN PANIER p        ON p.id_panier        = o.id_panier
  JOIN SITE sp         ON sp.id_site         = p.id_site;
@@a5_inscrire.sql APRES V_A5_COMMANDE_PLATE VIEW
