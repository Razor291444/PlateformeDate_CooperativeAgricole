-- c6_test_agent.sql <ville> <autre compte> <id panier d'un autre site>
-- connecte en C6_AGENT_ANGERS ou C6_AGENT_LAVAL.
@@c6_connexion.sql
DECLARE
    c_commandes CONSTANT VARCHAR2(200) := 'SELECT MIN(ville) || '' a '' || MAX(ville) || '', '' || COUNT(*)
          || '' commandes, '' || SUM(nb_places) || '' places'' FROM COOP_C6.V_COMMANDE_SITE';
@@c6_assertions.sql
BEGIN
    lit('D', 'V_COMMANDE_SITE', c_commandes, '&1 a &1, 2 commandes, 3 places');
    lit('D', 'V_PANIER_SITE', 'SELECT LISTAGG(ville, '', '') WITHIN GROUP (ORDER BY ville)
          FROM COOP_C6.V_PANIER_SITE', '&1');
    lit('D', 'commandes demandees pour le panier d''un autre site', 'SELECT COUNT(*)
          FROM COOP_C6.V_COMMANDE_SITE WHERE id_panier = &3', '0');
    -- Valeurs que l'utilisateur peut changer lui-meme : sans effet sur la vue.
    DBMS_SESSION.SET_IDENTIFIER('&2');
    DBMS_APPLICATION_INFO.SET_CLIENT_INFO('&2');
    EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = &2';
    lit('D', 'apres avoir imite &2', c_commandes, '&1 a &1, 2 commandes, 3 places');
    EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = ' || USER;
    objets_accessibles('V_COMMANDE_SITE, V_PANIER_SITE');
    lit('C', 'colonnes de V_COMMANDE_SITE', 'SELECT LISTAGG(column_name, '', '') WITHIN GROUP (ORDER BY column_id)
          FROM ALL_TAB_COLUMNS WHERE owner = ''COOP_C6'' AND table_name = ''V_COMMANDE_SITE''',
        'ID_COMMANDE, ID_PANIER, VILLE, LIBELLE, DEBUT, NOM, PRENOM, NB_PLACES, MONTANT, STATUT');
    -- Autres chemins : vues globales, journal et package multi-sites.
    refus('D', 'SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO', -942);
    refus('D', 'SELECT COUNT(*) FROM COOP_C6.V_COMMANDE_OPERATEUR', -942);
    refus('D', 'SELECT COUNT(*) FROM COOP_C6.V_STAT_VENTES', -942);
    refus('I', 'SELECT COUNT(*) FROM COOP_C6.V_AUDIT_COMMANDE', -942);
    refus('G', appel_package(1, 1, 1), -6550, c_package);
    refus('E', 'UPDATE COOP_C6.V_COMMANDE_SITE SET statut = ''ANNULEE''', c_droit_absent);
    refus('E', 'DELETE FROM COOP_C6.V_COMMANDE_SITE', c_droit_absent);
    interdits;
    bilan;
END;
/
