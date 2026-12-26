-- C7 : l'agent d'Angers a recu par erreur des droits complets sur COMMANDE
SET FEEDBACK 1
SELECT privilege, table_name FROM USER_TAB_PRIVS_RECD WHERE table_name IN ('COMMANDE', 'PKG_COMMANDE_GROUPEE');
-- Seule sa commande apparait ; celles de Laval n'existent pas pour lui
SELECT id_commande, id_panier, nb_places, statut FROM COOP_C7.COMMANDE;
UPDATE COOP_C7.COMMANDE SET statut = 'ANNULEE' WHERE id_panier = 9000000000003;
DELETE FROM COOP_C7.COMMANDE WHERE id_panier <> 9000000000002;
UPDATE COOP_C7.PANIER SET id_site = 3 WHERE id_panier = 9000000000002;
-- Package multi-sites : Angers et Laval
DECLARE
  l COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes := COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 9000000000002; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000003; l(2).nb_places := 1;
  COOP_C7.PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
SELECT COUNT(*) AS commandes_visibles FROM COOP_C7.COMMANDE;
