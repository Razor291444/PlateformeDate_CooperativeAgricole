-- c6_test_analyste.sql - connecte en C6_ANALYSTE.
@@c6_connexion.sql
DECLARE
@@c6_assertions.sql
BEGIN
    lit('A', 'V_STAT_VENTES, places confirmees par site', 'SELECT LISTAGG(ville || '' '' || places, '', '')
          WITHIN GROUP (ORDER BY ville) FROM (SELECT ville, SUM(places_confirmees) AS places
          FROM COOP_C6.V_STAT_VENTES GROUP BY ville)', 'Angers 3, Laval 3, Le Mans 2');
    lit('A', 'V_PANIER_DISPO, places restantes', 'SELECT LISTAGG(ville || '' '' || places_restantes, '', '')
          WITHIN GROUP (ORDER BY ville) FROM COOP_C6.V_PANIER_DISPO', 'Angers 7, Laval 2, Le Mans 1');
    objets_accessibles('V_PANIER_DISPO, V_STAT_VENTES');
    lit('C', 'colonnes personnelles ou identifiant client accessibles', 'SELECT COUNT(*) FROM ALL_TAB_COLUMNS
          WHERE owner = ''COOP_C6'' AND (column_name LIKE ''%NOM%'' OR column_name LIKE ''%EMAIL%''
          OR column_name LIKE ''%COURRIEL%'' OR column_name LIKE ''%TELEPHONE%''
          OR column_name LIKE ''%PERSONNE%'' OR column_name LIKE ''%CLIENT%'')', '0');
    refus('C', 'SELECT email_source FROM COOP_C6.V_STAT_VENTES', -904);
    refus('C', 'SELECT COUNT(*) FROM COOP_C6.V_CLIENT_OPERATEUR', -942);
    refus('I', 'SELECT COUNT(*) FROM COOP_C6.V_AUDIT_COMMANDE', -942);
    refus('E', 'DELETE FROM COOP_C6.V_PANIER_DISPO', c_droit_absent);
    refus('E', 'UPDATE COOP_C6.V_PANIER_DISPO SET capacite = 100', c_droit_absent);
    refus('E', 'INSERT INTO COOP_C6.V_PANIER_DISPO (id_panier) VALUES (1)', c_droit_absent);
    refus('E', 'GRANT SELECT ON COOP_C6.V_STAT_VENTES TO PUBLIC', -1031);
    refus('G', appel_package(1, 1, 1), -6550, c_package);
    IF c_recent THEN    -- droit READ
        refus('E', 'LOCK TABLE COOP_C6.V_PANIER_DISPO IN EXCLUSIVE MODE', c_droit_absent);
    ELSE                -- droit SELECT, le seul disponible sur 11g
        BEGIN
            EXECUTE IMMEDIATE 'LOCK TABLE COOP_C6.V_PANIER_DISPO IN EXCLUSIVE MODE';
            DBMS_OUTPUT.PUT_LINE('LIMITE E un lecteur peut verrouiller par LOCK TABLE sur 11g (documente)');
        EXCEPTION
            WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('INFO  E LOCK TABLE : ' || SQLERRM);
        END;
        ROLLBACK;
    END IF;
    interdits;

    -- L'autorisation vient bien du role : sans lui, la meme lecture est refusee.
    DBMS_SESSION.SET_ROLE('NONE');
    refus('K', 'SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO', -942);
    DBMS_SESSION.SET_ROLE('ROLE_C6_ANALYSTE');
    lit('K', 'role reactive, V_PANIER_DISPO', 'SELECT COUNT(*) FROM COOP_C6.V_PANIER_DISPO', '3');
    bilan;
END;
/
