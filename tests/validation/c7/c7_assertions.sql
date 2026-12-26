    -- c7_assertions.sql - declarations incluses dans les blocs de test (@@).
    v_controles PLS_INTEGER := 0;
    v_ecarts    PLS_INTEGER := 0;

    PROCEDURE noter(p_ok BOOLEAN, p_texte VARCHAR2) IS
    BEGIN
        v_controles := v_controles + 1;
        IF NOT p_ok THEN v_ecarts := v_ecarts + 1; END IF;
        DBMS_OUTPUT.PUT_LINE(CASE WHEN p_ok THEN 'OK    ' ELSE 'ECART ' END || p_texte);
    END;

    -- Lecture : une valeur exacte est attendue.
    PROCEDURE lit(p_libelle VARCHAR2, p_requete VARCHAR2, p_attendu VARCHAR2) IS
        v VARCHAR2(4000);
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        noter(NVL(v, '-') = p_attendu, p_libelle || ' : ' || NVL(v, '-')
            || CASE WHEN NVL(v, '-') = p_attendu THEN '' ELSE ' (attendu ' || p_attendu || ')' END);
    EXCEPTION
        WHEN OTHERS THEN noter(FALSE, p_libelle || ' : ' || SUBSTR(SQLERRM, 1, 150));
    END;

    -- Ecriture acceptee par Oracle : nombre exact de lignes touchees.
    PROCEDURE ecrit(p_libelle VARCHAR2, p_instruction VARCHAR2, p_lignes NUMBER) IS
        n NUMBER;
    BEGIN
        EXECUTE IMMEDIATE p_instruction;
        n := SQL%ROWCOUNT;
        noter(n = p_lignes, p_libelle || ' : ' || n || ' ligne(s)'
            || CASE WHEN n = p_lignes THEN '' ELSE ' (attendu ' || p_lignes || ')' END);
    EXCEPTION
        WHEN OTHERS THEN noter(FALSE, p_libelle || ' : ' || SUBSTR(SQLERRM, 1, 150));
    END;

    -- Refus : le code exact, et un extrait du message, sinon ecart.
    PROCEDURE refus(p_libelle VARCHAR2, p_instruction VARCHAR2, p_code NUMBER, p_extrait VARCHAR2 DEFAULT NULL) IS
        v_message VARCHAR2(2000) := 'EXECUTE A TORT';
        v_pile    VARCHAR2(4000);
        v_code    NUMBER := 0;
    BEGIN
        BEGIN
            EXECUTE IMMEDIATE p_instruction;
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                v_message := SQLERRM;
                v_pile := DBMS_UTILITY.FORMAT_ERROR_STACK || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;
        END;
        noter(v_code = p_code AND (p_extrait IS NULL OR INSTR(v_message || v_pile, p_extrait) > 0),
              p_libelle || ' : ' || SUBSTR(REPLACE(v_message, CHR(10), ' '), 1, 120)
              || CASE WHEN INSTR(v_pile, p_extrait) > 0 AND INSTR(v_message, p_extrait) = 0
                      THEN ' [dans ' || p_extrait || ']' END);
    END;

    FUNCTION insertion(p_id NUMBER, p_panier NUMBER, p_places NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN 'INSERT INTO COOP_C7.COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)'
            || ' VALUES (' || p_id || ', 9000000000001, ' || p_panier || ', TIMESTAMP ''2026-01-01 09:00:00'', '
            || p_places || ', 1, ''CONFIRMEE'')';
    END;

    -- Appel du package C2 ; 0 place : pas de ligne pour ce site.
    FUNCTION appel(p_angers NUMBER, p_laval NUMBER, p_mans NUMBER) RETURN VARCHAR2 IS
        v VARCHAR2(4000) := 'DECLARE l COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes := COOP_C7.PKG_COMMANDE_GROUPEE.t_lignes(); g NUMBER; BEGIN ';
        PROCEDURE ligne(p_panier NUMBER, p_places NUMBER) IS
        BEGIN
            IF p_places > 0 THEN
                v := v || 'l.EXTEND; l(l.LAST).id_client_source := 9000000000002; l(l.LAST).id_panier := ' || p_panier
                       || '; l(l.LAST).nb_places := ' || p_places || '; ';
            END IF;
        END;
    BEGIN
        ligne(9000000000002, p_angers); ligne(9000000000003, p_laval); ligne(9000000000004, p_mans);
        RETURN v || 'COOP_C7.PKG_COMMANDE_GROUPEE.passer_commande(l, g); END;';
    END;

    FUNCTION par_site(p_objet VARCHAR2) RETURN VARCHAR2 IS   -- 'Angers 1, Laval 2, ...'
    BEGIN
        RETURN 'SELECT LISTAGG(ville || '' '' || nb, '', '') WITHIN GROUP (ORDER BY ville) FROM (SELECT CASE id_panier'
            || ' WHEN 9000000000002 THEN ''Angers'' WHEN 9000000000003 THEN ''Laval'' ELSE ''Le Mans'' END AS ville,'
            || ' COUNT(*) AS nb FROM ' || p_objet || ' GROUP BY id_panier)';
    END;

    PROCEDURE bilan(p_partie VARCHAR2) IS
    BEGIN
        ROLLBACK;
        IF v_ecarts > 0 THEN
            RAISE_APPLICATION_ERROR(-20914, 'ECHEC C7 ' || p_partie || ' : ' || v_ecarts
                || ' ecart(s) sur ' || v_controles || ' controles');
        END IF;
        DBMS_OUTPUT.PUT_LINE('C7 ' || p_partie || ' : les ' || v_controles || ' controles sont passes.');
    END;
