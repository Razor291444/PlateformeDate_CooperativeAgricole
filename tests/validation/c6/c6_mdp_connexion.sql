-- c6_mdp_connexion.sql - compte cree par le test des mots de passe : identite,
-- role et lecture d'une vue de ce role.
@@c6_connexion.sql
SET HEADING OFF
SELECT 'Lecture de V_PANIER_DISPO : ' || COUNT(*) || ' paniers' FROM COOP_C6.V_PANIER_DISPO;
EXIT
