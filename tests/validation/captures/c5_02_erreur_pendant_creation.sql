-- C5 : erreur volontaire a la 2e insertion (compte jetable COOP_C5 seulement)
SELECT C5_OUTILS.COMPTE AS avant_l_appel FROM DUAL;
EXEC C5_ERREUR.ARMER('INSERT', 2)
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 1;
  l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 1;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
END;
/
-- Contenu des tables juste avant l'erreur : la 1re commande etait bien ecrite
SELECT C5_ERREUR.CONSTAT AS au_moment_de_l_erreur FROM DUAL;
-- Avant tout ROLLBACK de l'appelant : tout a ete annule par le package
SELECT C5_OUTILS.COMPTE AS apres_l_erreur FROM DUAL;
SELECT * FROM C5_PLACES ORDER BY id_panier;
