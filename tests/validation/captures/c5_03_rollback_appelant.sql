-- C5 : l'appel reussit, puis l'appelant fait ROLLBACK
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 4;
  l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000003; l(2).nb_places := 2;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
SELECT id_groupe, id_commande, id_panier, nb_places, statut FROM COMMANDE WHERE id_groupe = :groupe;
SELECT C5_OUTILS.COMPTE AS dans_la_transaction, C5_OUTILS.PLACES AS places FROM DUAL;
ROLLBACK;
SELECT id_groupe, id_commande, id_panier, nb_places, statut FROM COMMANDE WHERE id_groupe = :groupe;
SELECT C5_OUTILS.COMPTE AS apres_rollback, C5_OUTILS.PLACES AS places FROM DUAL;
