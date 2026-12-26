-- C6 : l'operateur reserve sur trois sites avec le package C2
SET FEEDBACK 6
SELECT role FROM SESSION_ROLES;
SELECT id_client_source, nom, prenom, site_origine FROM COOP_C6.V_CLIENT_OPERATEUR;
DECLARE
  l COOP_C6.PKG_COMMANDE_GROUPEE.t_lignes := COOP_C6.PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(3);
  l(1).id_client_source := 9000000000002; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000003; l(2).nb_places := 2;
  l(3).id_client_source := 9000000000001; l(3).id_panier := 9000000000004; l(3).nb_places := 1;
  COOP_C6.PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
COMMIT;
SELECT id_groupe, id_commande, ville, id_client_source, nb_places, montant, statut
  FROM COOP_C6.V_COMMANDE_OPERATEUR WHERE id_groupe = :groupe ORDER BY id_commande;
