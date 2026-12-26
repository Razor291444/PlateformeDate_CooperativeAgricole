    -- c6_assertions.sql - declarations incluses dans les blocs de test (@@).
    -- Un refus n'est accepte que si le CODE et un EXTRAIT du message sont ceux
    -- attendus pour cette version. Toute autre erreur est un ecart.
    c_recent    CONSTANT BOOLEAN := DBMS_DB_VERSION.VERSION >= 12;
    -- Objet visible mais droit absent : ORA-41900 sur 26ai, ORA-01031 sur 11g.
    -- Objet entierement cache : ORA-00942 sur les deux versions.
    c_droit_absent CONSTANT NUMBER := CASE WHEN DBMS_DB_VERSION.VERSION >= 23 THEN -41900 ELSE -1031 END;
    c_package      CONSTANT VARCHAR2(80) := 'PLS-00201: identifier ''COOP_C6.PKG_COMMANDE_GROUPEE''';
    v_controles PLS_INTEGER := 0;
    v_ecarts    PLS_INTEGER := 0;

    PROCEDURE noter(p_ok BOOLEAN, p_texte VARCHAR2) IS
    BEGIN
        v_controles := v_controles + 1;
        IF NOT p_ok THEN v_ecarts := v_ecarts + 1; END IF;
        DBMS_OUTPUT.PUT_LINE(CASE WHEN p_ok THEN 'OK    ' ELSE 'ECART ' END || p_texte);
    END;

    PROCEDURE lit(p_test VARCHAR2, p_libelle VARCHAR2, p_requete VARCHAR2, p_attendu VARCHAR2) IS
        v VARCHAR2(4000);
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        noter(NVL(v, '-') = p_attendu, p_test || ' ' || p_libelle || ' : ' || NVL(v, '-')
            || CASE WHEN NVL(v, '-') = p_attendu THEN '' ELSE ' (attendu ' || p_attendu || ')' END);
    EXCEPTION
        WHEN OTHERS THEN noter(FALSE, p_test || ' ' || p_libelle || ' : ' || SUBSTR(SQLERRM, 1, 150));
    END;

    PROCEDURE refus(p_test VARCHAR2, p_instruction VARCHAR2, p_code NUMBER, p_extrait VARCHAR2 DEFAULT NULL) IS
        v_message VARCHAR2(2000);
        v_code    NUMBER := 0;
    BEGIN
        BEGIN
            EXECUTE IMMEDIATE p_instruction;
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                v_message := SQLERRM;
        END;
        noter(v_code = p_code AND (p_extrait IS NULL OR INSTR(v_message, p_extrait) > 0),
              p_test || ' ' || RPAD(SUBSTR(REPLACE(p_instruction, CHR(10), ' '), 1, 78), 78) || ' : '
              || CASE WHEN v_code = 0 THEN 'EXECUTE A TORT'
                      ELSE SUBSTR(REPLACE(v_message, CHR(10), ' '), 1, 100) END);
    END;

    -- Meme texte pour l'operateur (accepte) et pour les autres (refuse).
    FUNCTION appel_package(p_angers NUMBER, p_laval NUMBER, p_mans NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN 'DECLARE l COOP_C6.PKG_COMMANDE_GROUPEE.t_lignes := COOP_C6.PKG_COMMANDE_GROUPEE.t_lignes(); g NUMBER;
BEGIN l.EXTEND(3);
l(1).id_client_source := 9000000000002; l(1).id_panier := 9000000000002; l(1).nb_places := ' || p_angers || ';
l(2).id_client_source := 9000000000002; l(2).id_panier := 9000000000003; l(2).nb_places := ' || p_laval || ';
l(3).id_client_source := 9000000000001; l(3).id_panier := 9000000000004; l(3).nb_places := ' || p_mans || ';
COOP_C6.PKG_COMMANDE_GROUPEE.passer_commande(l, g); END;';
    END;

    -- Commun a tous les comptes metier : tables, journal, sequences, administration.
    -- p_code_role : refus de transmettre un role, selon qu'il est detenu ou non.
    PROCEDURE interdits(p_code_role NUMBER DEFAULT CASE WHEN DBMS_DB_VERSION.VERSION >= 23 THEN -1924 ELSE -1919 END) IS
        TYPE t_noms IS TABLE OF VARCHAR2(30);
        v_tables t_noms := t_noms('SITE', 'PERSONNE', 'CLIENT_SOURCE', 'PANIER', 'GROUPE',
                                  'COMMANDE', 'AUDIT_COMMANDE', 'COMPTE_SITE');
    BEGIN
        FOR i IN 1 .. v_tables.COUNT LOOP
            refus('B', 'SELECT COUNT(*) FROM COOP_C6.' || v_tables(i), -942);
        END LOOP;
        refus('H', 'INSERT INTO COOP_C6.COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places,'
            || ' montant, statut) VALUES (9000000000101, 9000000000001, 9000000000002, SYSTIMESTAMP, 1, 1, ''CONFIRMEE'')', -942);
        refus('H', 'UPDATE COOP_C6.COMMANDE SET nb_places = nb_places + 1', -942);
        refus('H', 'DELETE FROM COOP_C6.COMMANDE', -942);
        refus('H', 'UPDATE COOP_C6.PANIER SET capacite = capacite + 100', -942);
        refus('H', 'INSERT INTO COOP_C6.COMPTE_SITE (compte, id_site) VALUES (USER, 4)', -942);
        refus('H', 'SELECT COOP_C6.SEQ_COMMANDE.NEXTVAL FROM DUAL', -942);
        refus('I', 'UPDATE COOP_C6.AUDIT_COMMANDE SET utilisateur_bd = ''AUTRE''', -942);
        refus('I', 'DELETE FROM COOP_C6.AUDIT_COMMANDE', -942);
        refus('J', 'CREATE TABLE ESSAI_INTERDIT (n NUMBER)', -1031);
        refus('J', 'CREATE VIEW ESSAI_INTERDIT AS SELECT 1 AS n FROM DUAL', -1031);
        refus('J', 'CREATE PROCEDURE ESSAI_INTERDIT IS BEGIN NULL; END;', -1031);
        refus('J', 'CREATE USER ESSAI_INTERDIT IDENTIFIED EXTERNALLY', -1031);
        refus('J', 'DROP TABLE COOP_C6.COMMANDE', -942);
        refus('J', 'GRANT ROLE_C6_OPERATEUR TO PUBLIC', p_code_role);
        -- Changer de schema par defaut ne donne aucun droit.
        EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = COOP_C6';
        refus('K', 'SELECT COUNT(*) FROM COMMANDE', -942);
        EXECUTE IMMEDIATE 'ALTER SESSION SET CURRENT_SCHEMA = ' || USER;
    END;

    -- Liste exacte des objets de COOP_C6 accessibles a cette session, que le droit
    -- soit direct, recu par un role ou donne a PUBLIC.
    PROCEDURE objets_accessibles(p_attendu VARCHAR2) IS
    BEGIN
        lit('K', 'objets de COOP_C6 accessibles', 'SELECT LISTAGG(object_name, '', '') WITHIN GROUP (ORDER BY object_name)
              FROM ALL_OBJECTS WHERE owner = ''COOP_C6''', p_attendu);
    END;

    PROCEDURE bilan IS
    BEGIN
        ROLLBACK;
        IF v_ecarts > 0 THEN
            RAISE_APPLICATION_ERROR(-20958, 'ECHEC C6 ' || USER || ' : ' || v_ecarts
                || ' ecart(s) sur ' || v_controles || ' controles');
        END IF;
        DBMS_OUTPUT.PUT_LINE('C6 ' || USER || ' : les ' || v_controles || ' controles sont passes.');
    END;
