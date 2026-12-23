-- C5 : un groupe valide sur trois sites, puis son annulation metier
SET FEEDBACK 6
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(3);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 2;
  l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 3;
  l(3).id_client_source := 9000000000002; l(3).id_panier := 9000000000004; l(3).nb_places := 1;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
  INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (:groupe);
  COMMIT;
END;
/
SELECT * FROM C5_PLACES ORDER BY id_panier;
-- Nouvelle transaction : les commandes sont annulees, pas supprimees
UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_groupe = :groupe AND statut = 'CONFIRMEE';
COMMIT;
SELECT id_groupe, id_commande, id_panier, nb_places, statut FROM COMMANDE WHERE id_groupe = :groupe;
SELECT * FROM C5_PLACES ORDER BY id_panier;
SELECT operation, id_commande, ancien_statut, nouveau_statut, ancien_nb_places, nouveau_nb_places
  FROM AUDIT_COMMANDE WHERE nouvel_id_groupe = :groupe ORDER BY id_audit;
