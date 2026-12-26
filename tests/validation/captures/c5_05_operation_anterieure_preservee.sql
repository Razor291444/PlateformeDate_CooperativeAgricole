-- C5 : l'appelant ecrit une commande, puis son groupe est refuse
SET FEEDBACK 6
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (9000000000201, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
SAVEPOINT avant_groupe;
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000004; l(2).nb_places := 4;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
-- Sans ROLLBACK : la commande anterieure et sa trace sont la, rien du groupe
SELECT id_commande, id_groupe, id_panier, nb_places, statut FROM COMMANDE;
SELECT operation, id_commande, nouveau_statut, nouveau_nb_places AS apres FROM AUDIT_COMMANDE;
SELECT COUNT(*) AS groupes FROM GROUPE;
-- Le point de sauvegarde de l'appelant existe toujours
ROLLBACK TO SAVEPOINT avant_groupe;
SELECT COUNT(*) AS commande_anterieure FROM COMMANDE WHERE id_commande = 9000000000201;
ROLLBACK;
