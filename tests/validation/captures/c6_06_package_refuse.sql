-- C6 : l'analyste appelle le package, sans en avoir le droit
SET FEEDBACK 6
SELECT role FROM SESSION_ROLES;
DECLARE
  l COOP_C6.PKG_COMMANDE_GROUPEE.t_lignes;
BEGIN
  COOP_C6.PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
-- Il ne peut pas non plus ecrire par sa vue
UPDATE COOP_C6.V_PANIER_DISPO SET capacite = 100;
