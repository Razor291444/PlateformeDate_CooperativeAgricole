-- c7_1_avant.sql - C7_AGENT_ANGERS, droits abusifs, politiques INACTIVES : C6 seul
-- est contourne. C'est le constat que C7 doit corriger.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    lit('D avant : par sa vue C6', 'SELECT MIN(ville) || '' a '' || MAX(ville) FROM COOP_C7.V_COMMANDE_SITE', 'Angers a Angers');
    lit('D avant : table COMMANDE, tous les sites visibles', par_site('COOP_C7.COMMANDE'), 'Angers 1, Laval 2, Le Mans 1');
    lit('D avant : courriels et telephones lisibles', 'SELECT COUNT(email_source) || '' et '' || COUNT(telephone_source)
          FROM COOP_C7.CLIENT_SOURCE', '2 et 2');
    ecrit('D avant : annuler les commandes de Laval', 'UPDATE COOP_C7.COMMANDE SET statut = ''ANNULEE''
          WHERE id_panier = 9000000000003', 2);
    ROLLBACK;
    ecrit('D avant : inserer une commande a Laval', insertion(9000000000101, 9000000000003, 1), 1);
    ROLLBACK;
    ecrit('D avant : changer le site de son panier', 'UPDATE COOP_C7.PANIER SET id_site = 3 WHERE id_panier = 9000000000002', 1);
    ROLLBACK;
    EXECUTE IMMEDIATE appel(1, 1, 0);
    lit('D avant : package sur Angers et Laval', par_site('COOP_C7.COMMANDE'), 'Angers 2, Laval 3, Le Mans 1');
    bilan('avant activation');
END;
/
EXIT
