-- c7_5_proprietaire.sql - COOP_C7 : le proprietaire n'est pas filtre.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    lit('F proprietaire, table COMMANDE', par_site('COOP_C7.COMMANDE'), 'Angers 1, Laval 2, Le Mans 1');
    lit('F proprietaire, coordonnees', 'SELECT COUNT(email_source) || '' et '' || COUNT(telephone_source) FROM COOP_C7.CLIENT_SOURCE', '2 et 2');
    bilan('proprietaire');
END;
/
EXIT
