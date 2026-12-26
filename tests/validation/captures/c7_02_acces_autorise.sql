-- C7 : l'operateur, autorise sur tous les sites, reserve avec le package C2
SET FEEDBACK 6
SELECT role FROM SESSION_ROLES;
DECLARE
  l COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes := COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(3);
  l(1).id_client_source := 9000000000002; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000003; l(2).nb_places := 2;
  l(3).id_client_source := 9000000000001; l(3).id_panier := 9000000000004; l(3).nb_places := 1;
  COOP_C7.PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
SELECT id_groupe, id_commande, ville, nb_places, statut FROM COOP_C7.V_COMMANDE_OPERATEUR ORDER BY id_commande;
SELECT ville, capacite, places_confirmees, places_restantes FROM COOP_C7.V_PANIER_DISPO ORDER BY id_site;
ROLLBACK;
