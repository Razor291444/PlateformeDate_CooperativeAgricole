-- C6 : agent de site, memes requetes, resultats differents
SET FEEDBACK 6
SELECT role FROM SESSION_ROLES;
SELECT id_commande, ville, nom, prenom, nb_places, statut
  FROM COOP_C6.V_COMMANDE_SITE ORDER BY 1;
SELECT ville, capacite, places_restantes FROM COOP_C6.V_PANIER_SITE;
-- Commandes des autres sites
SELECT COUNT(*) AS autres_sites FROM COOP_C6.V_COMMANDE_SITE
 WHERE ville <> (SELECT MIN(ville) FROM COOP_C6.V_PANIER_SITE);
-- Se declarer sous un autre nom : sans effet sur la vue
EXEC DBMS_SESSION.SET_IDENTIFIER('C6_AGENT_LE_MANS')
SELECT DISTINCT ville FROM COOP_C6.V_COMMANDE_SITE;
-- Coordonnees et vue de tous les sites : inaccessibles
SELECT email_source FROM COOP_C6.V_COMMANDE_SITE;
SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO;
