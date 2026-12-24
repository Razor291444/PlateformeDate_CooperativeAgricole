/*
 * a5_06_reconstruire.sql  (Ahmed Moubarak LAHLYAL)
 * A5 / L3 : jointure des six relations obtenues par a5_05. Memes colonnes, meme ordre
 * que le fichier a plat. Chaque jointure suit une cle etrangere vers une cle primaire :
 * elle trouve une seule ligne, donc n'ajoute rien. Seul le groupe peut manquer.
 *   @a5_06_reconstruire.sql <JETON>
 */
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE JETON = '&1'
@@a5_inscrire.sql AVANT V_A5_RECONSTRUITE VIEW
CREATE VIEW V_A5_RECONSTRUITE AS
SELECT o.id_commande, o.date_commande, o.nb_places, o.montant, o.statut, g.id_groupe,
       c.id_client_source, c.nom_source, c.prenom_source, c.email_source, c.telephone_source, c.ville_source, c.date_inscription_source,
       e.id_personne, e.courriel_normalise,
       sc.id_site AS client_site_id, sc.nom AS client_site_nom, sc.ville AS client_site_ville, sc.role AS client_site_role,
       p.id_panier, p.libelle, p.categorie, p.debut, p.duree_minutes, p.capacite, p.prix_unitaire,
       sp.id_site AS panier_site_id, sp.nom AS panier_site_nom, sp.ville AS panier_site_ville, sp.role AS panier_site_role
  FROM A5_COMMANDE o
  LEFT JOIN A5_GROUPE g   ON g.id_groupe        = o.id_groupe      -- groupe facultatif
  JOIN A5_CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
  JOIN A5_PERSONNE e      ON e.id_personne      = c.id_personne
  JOIN A5_SITE sc         ON sc.id_site         = c.id_site_origine
  JOIN A5_PANIER p        ON p.id_panier        = o.id_panier
  JOIN A5_SITE sp         ON sp.id_site         = p.id_site;
@@a5_inscrire.sql APRES V_A5_RECONSTRUITE VIEW
