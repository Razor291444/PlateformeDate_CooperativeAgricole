-- c6_test_operateur_package.sql - connecte en C6_OPERATEUR : appel autorise, valide.
@@c6_connexion.sql
DECLARE
@@c6_assertions.sql
BEGIN
    lit('A', 'V_CLIENT_OPERATEUR', 'SELECT LISTAGG(prenom, '', '') WITHIN GROUP (ORDER BY prenom)
          FROM COOP_C6.V_CLIENT_OPERATEUR', 'Camille, Dominique');
    EXECUTE IMMEDIATE appel_package(1, 2, 1);
    COMMIT;
    lit('F', 'groupe cree sur trois sites', 'SELECT LISTAGG(ville || '' '' || nb_places || '' '' || statut, '', '')
          WITHIN GROUP (ORDER BY id_panier) FROM COOP_C6.V_COMMANDE_OPERATEUR
          WHERE id_groupe = (SELECT MAX(id_groupe) FROM COOP_C6.V_COMMANDE_OPERATEUR)',
        'Angers 1 CONFIRMEE, Laval 2 CONFIRMEE, Le Mans 1 CONFIRMEE');
    lit('F', 'places restantes', 'SELECT LISTAGG(ville || '' '' || places_restantes, '', '')
          WITHIN GROUP (ORDER BY ville) FROM COOP_C6.V_PANIER_DISPO', 'Angers 7, Laval 2, Le Mans 1');
    bilan;
END;
/
