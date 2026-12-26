-- C6 : l'analyste tente de lire les tables sources
SET FEEDBACK 6
SELECT nom_source, email_source, telephone_source FROM COOP_C6.CLIENT_SOURCE;
SELECT COUNT(*) FROM COOP_C6.COMMANDE;
-- Changer de schema par defaut ne donne aucun droit
ALTER SESSION SET CURRENT_SCHEMA = COOP_C6;
SELECT COUNT(*) FROM COMMANDE;
-- L'autorisation vient du role : sans lui, meme la vue est refusee
SET ROLE NONE;
SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO;
SET ROLE ROLE_C6_ANALYSTE;
SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO;
