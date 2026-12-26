-- c6_test_operateur_refus.sql - connecte en C6_OPERATEUR : tout doit etre refuse.
@@c6_connexion.sql
DECLARE
@@c6_assertions.sql
BEGIN
    objets_accessibles('PKG_COMMANDE_GROUPEE, V_CLIENT_OPERATEUR, V_COMMANDE_OPERATEUR, V_PANIER_DISPO');
    lit('C', 'colonnes de V_CLIENT_OPERATEUR', 'SELECT LISTAGG(column_name, '', '') WITHIN GROUP (ORDER BY column_id)
          FROM ALL_TAB_COLUMNS WHERE owner = ''COOP_C6'' AND table_name = ''V_CLIENT_OPERATEUR''',
        'ID_CLIENT_SOURCE, NOM, PRENOM, SITE_ORIGINE');
    refus('I', 'SELECT COUNT(*) FROM COOP_C6.V_AUDIT_COMMANDE', -942);
    refus('H', 'UPDATE COOP_C6.V_COMMANDE_OPERATEUR SET statut = ''ANNULEE''', c_droit_absent);
    refus('H', 'DELETE FROM COOP_C6.V_COMMANDE_OPERATEUR', c_droit_absent);
    refus('J', 'GRANT EXECUTE ON COOP_C6.PKG_COMMANDE_GROUPEE TO PUBLIC', -1031);
    interdits(-1932);
    -- Les regles metier s'appliquent aussi a l'operateur : Le Mans a 3 places.
    refus('F', appel_package(1, 1, 3), -20107, 'panier 9000000000004');
    DBMS_SESSION.SET_ROLE('NONE');
    refus('K', appel_package(1, 1, 1), -6550, c_package);
    bilan;
END;
/
