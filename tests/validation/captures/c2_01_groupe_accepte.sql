-- C2 : un groupe, trois commandes sur trois sites
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(3);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 2;
  l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 3;
  l(3).id_client_source := 9000000000002; l(3).id_panier := 9000000000004; l(3).nb_places := 1;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
SELECT c.id_groupe, c.id_commande, s.ville, c.id_panier, x.nom_source AS client, c.nb_places, c.montant, c.statut
  FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier
  JOIN SITE s ON s.id_site = p.id_site JOIN CLIENT_SOURCE x ON x.id_client_source = c.id_client_source
 WHERE c.id_groupe = :groupe ORDER BY c.id_commande;
-- L'appelant decide : ici, annulation pour ne rien laisser dans la base
ROLLBACK;
