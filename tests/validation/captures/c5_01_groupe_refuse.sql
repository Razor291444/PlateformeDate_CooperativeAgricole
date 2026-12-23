-- C5 : Angers et Laval possibles, 4 places au Mans pour une capacite de 3
SELECT * FROM C5_PLACES ORDER BY id_panier;
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(3);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 2;
  l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 1;
  l(3).id_client_source := 9000000000002; l(3).id_panier := 9000000000004; l(3).nb_places := 4;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
-- Avant tout ROLLBACK de l'appelant : aucune reservation partielle
SELECT (SELECT COUNT(*) FROM GROUPE) AS groupes, (SELECT COUNT(*) FROM COMMANDE) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE) AS traces FROM DUAL;
SELECT * FROM C5_PLACES ORDER BY id_panier;
