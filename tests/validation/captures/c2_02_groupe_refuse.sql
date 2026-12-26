-- C2 : 1 place a Angers (possible) et 6 places a Laval (capacite 5)
SELECT (SELECT COUNT(*) FROM GROUPE) AS groupes, (SELECT COUNT(*) FROM COMMANDE) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE) AS traces FROM DUAL;
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 6;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
-- Ni groupe, ni commande a Angers, ni trace : memes totaux qu'avant
SELECT (SELECT COUNT(*) FROM GROUPE) AS groupes, (SELECT COUNT(*) FROM COMMANDE) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE) AS traces FROM DUAL;
SELECT COUNT(*) AS commandes_du_jeu FROM COMMANDE
 WHERE id_panier IN (9000000000002, 9000000000003) AND id_client_source = 9000000000001;
ROLLBACK;
