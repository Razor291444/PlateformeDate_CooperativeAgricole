-- c7_2_agent.sql - C7_AGENT_ANGERS, memes droits abusifs, politiques ACTIVES.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    -- Lectures, par plusieurs chemins.
    lit('B sa vue C6', 'SELECT MIN(ville) || '' a '' || MAX(ville) || '', '' || COUNT(*) FROM COOP_C7.V_COMMANDE_SITE', 'Angers a Angers, 1');
    lit('C table COMMANDE', par_site('COOP_C7.COMMANDE'), 'Angers 1');
    lit('C commandes de Laval demandees', 'SELECT COUNT(*) FROM COOP_C7.COMMANDE WHERE id_panier = 9000000000003', '0');
    lit('F vue de tous les sites donnee par erreur', par_site('COOP_C7.V_COMMANDE_OPERATEUR'), 'Angers 1');
    lit('C coordonnees de CLIENT_SOURCE', 'SELECT COUNT(*) || '' clients, '' || COUNT(email_source) || '' courriel, ''
          || COUNT(telephone_source) || '' telephone'' FROM COOP_C7.CLIENT_SOURCE', '2 clients, 0 courriel, 0 telephone');
    lit('C courriel de PERSONNE', 'SELECT COUNT(*) || '' personnes, '' || COUNT(courriel_normalise) || '' courriel''
          FROM COOP_C7.PERSONNE', '2 personnes, 0 courriel');
    lit('F deviner un courriel par une condition', 'SELECT COUNT(*) FROM COOP_C7.CLIENT_SOURCE
          WHERE email_source = ''camille@example.test'' OR email_source LIKE ''c%''', '0');

    -- Valeurs que l'utilisateur peut changer lui-meme.
    DBMS_SESSION.SET_IDENTIFIER('C7_AGENT_LAVAL');
    DBMS_APPLICATION_INFO.SET_CLIENT_INFO('COOP_C7');
    EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = COOP_C7';
    lit('F identifiant et schema courant changes', par_site('COMMANDE'), 'Angers 1');
    EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = ' || USER;

    -- Retirer la protection ou elargir son perimetre.
    refus('F retirer la politique', 'BEGIN SYS.DBMS_RLS.DROP_POLICY(''COOP_C7'', ''COMMANDE'', ''C7_COMMANDE_SITE''); END;',
          -6550, 'DBMS_RLS');
    refus('F s''ajouter un site', 'INSERT INTO COOP_C7.COMPTE_SITE (compte, id_site) VALUES (USER, 3)', -942);
    refus('F appeler les regles', 'DECLARE v VARCHAR2(400); BEGIN v := COOP_C7.PKG_C7_SECURITE.commandes_du_site(''X'', ''Y''); END;',
          -6550, 'COOP_C7.PKG_C7_SECURITE');

    -- Ecritures directes : les droits existent, le perimetre s'impose.
    ecrit('E annuler les commandes de Laval', 'UPDATE COOP_C7.COMMANDE SET statut = ''ANNULEE'' WHERE id_panier = 9000000000003', 0);
    ecrit('E supprimer les commandes de Laval et du Mans', 'DELETE FROM COOP_C7.COMMANDE WHERE id_panier <> 9000000000002', 0);
    -- C7_PANIER_SITE s'applique aussi aux SELECT ... FOR UPDATE : le panier de Laval
    -- parait inexistant aux triggers et au package, qui refusent l'operation.
    -- En PL/SQL, ORA-01403 porte le code 100.
    refus('E inserer une commande a Laval', insertion(9000000000101, 9000000000003, 1), 100, 'TRG_CMD_CAPACITE');
    refus('E deplacer sa commande vers Laval', 'UPDATE COOP_C7.COMMANDE SET id_panier = 9000000000003', 100, 'TRG_CMD_CAPACITE');
    refus('E donner son panier a Laval', 'UPDATE COOP_C7.PANIER SET id_site = 3 WHERE id_panier = 9000000000002', -28115);
    ecrit('E augmenter la capacite de Laval', 'UPDATE COOP_C7.PANIER SET capacite = 100 WHERE id_panier = 9000000000003', 0);
    ecrit('B inserer une commande a Angers', insertion(9000000000101, 9000000000002, 1), 1);
    ROLLBACK;

    -- Les triggers comptent juste pour ce compte filtre : 2 places prises sur 10.
    refus('E Angers, 9 places de plus (C3)', insertion(9000000000101, 9000000000002, 9), -20003);
    refus('E Angers, capacite ramenee a 1 (Ruben)', 'UPDATE COOP_C7.PANIER SET capacite = 1 WHERE id_panier = 9000000000002', -20005);

    -- Package multi-sites donne par erreur.
    refus('F package, Angers et Laval', appel(1, 1, 0), -20105, 'panier inexistant (9000000000003)');
    lit('E package refuse, rien a Angers', par_site('COOP_C7.COMMANDE'), 'Angers 1');
    EXECUTE IMMEDIATE appel(1, 0, 0);
    lit('B package, Angers seul', par_site('COOP_C7.COMMANDE'), 'Angers 2');
    bilan('agent Angers');
END;
/
EXIT
