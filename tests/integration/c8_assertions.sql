    -- c8_assertions.sql - declarations incluses dans les blocs de test (@@).
    v_controles PLS_INTEGER := 0;
    v_ecarts    PLS_INTEGER := 0;

    PROCEDURE noter(p_ok BOOLEAN, p_texte VARCHAR2) IS
    BEGIN
        v_controles := v_controles + 1;
        IF NOT p_ok THEN v_ecarts := v_ecarts + 1; END IF;
        DBMS_OUTPUT.PUT_LINE(CASE WHEN p_ok THEN 'OK    ' ELSE 'ECART ' END || p_texte);
    END;

    PROCEDURE lit(p_libelle VARCHAR2, p_requete VARCHAR2, p_attendu VARCHAR2) IS
        v VARCHAR2(4000);
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        noter(NVL(v, '-') = p_attendu, p_libelle || ' : ' || NVL(v, '-')
            || CASE WHEN NVL(v, '-') = p_attendu THEN '' ELSE ' (attendu ' || p_attendu || ')' END);
    EXCEPTION
        WHEN OTHERS THEN noter(FALSE, p_libelle || ' : ' || SUBSTR(SQLERRM, 1, 150));
    END;

    -- Un refus n'est accepte que si le code, et l'extrait donne, sont exacts.
    PROCEDURE refus(p_libelle VARCHAR2, p_instruction VARCHAR2, p_code NUMBER, p_extrait VARCHAR2 DEFAULT NULL) IS
        v_message VARCHAR2(2000) := 'EXECUTE A TORT';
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
              p_libelle || ' : ' || SUBSTR(REPLACE(v_message, CHR(10), ' '), 1, 130));
    END;

    -- Paniers d'essai : Angers 10 places, Laval 5, Le Mans 3 ; p_autre : panier reel.
    FUNCTION appel(p_angers NUMBER, p_laval NUMBER, p_mans NUMBER, p_autre NUMBER DEFAULT NULL) RETURN VARCHAR2 IS
        v VARCHAR2(4000) := 'DECLARE l COOP.PKG_COMMANDE_GROUPEE.t_lignes := COOP.PKG_COMMANDE_GROUPEE.t_lignes(); g NUMBER; BEGIN ';
        PROCEDURE ligne(p_panier NUMBER, p_places NUMBER, p_date VARCHAR2 DEFAULT 'NULL') IS
        BEGIN
            IF p_places > 0 THEN
                v := v || 'l.EXTEND; l(l.LAST).id_client_source := 9000000000001; l(l.LAST).id_panier := ' || p_panier
                       || '; l(l.LAST).nb_places := ' || p_places || '; l(l.LAST).date_commande := ' || p_date || '; ';
            END IF;
        END;
    BEGIN
        ligne(9000000000002, p_angers); ligne(9000000000003, p_laval); ligne(9000000000004, p_mans);
        IF p_autre IS NOT NULL THEN ligne(p_autre, 1, 'TIMESTAMP ''2020-01-01 00:00:00'''); END IF;
        RETURN v || 'COOP.PKG_COMMANDE_GROUPEE.passer_commande(l, g); END;';
    END;

    FUNCTION essai(p_objet VARCHAR2) RETURN VARCHAR2 IS   -- commandes d'essai visibles, par ville
    BEGIN
        RETURN 'SELECT LISTAGG(ville || '' '' || nb_places || '' '' || statut, '', '') WITHIN GROUP (ORDER BY id_panier) FROM COOP.'
            || p_objet || ' WHERE id_panier IN (9000000000002, 9000000000003, 9000000000004)';
    END;

    PROCEDURE identite IS
        v_roles VARCHAR2(400); v_version VARCHAR2(200);
    BEGIN
        SELECT LISTAGG(role, ', ') WITHIN GROUP (ORDER BY role) INTO v_roles FROM SESSION_ROLES;
        SELECT banner INTO v_version FROM V$VERSION WHERE ROWNUM = 1;
        DBMS_OUTPUT.PUT_LINE('Compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ', service '
            || SYS_CONTEXT('USERENV', 'SERVICE_NAME') || ', roles ' || NVL(v_roles, 'aucun') || ', ' || SUBSTR(v_version, 1, 48));
    END;

    PROCEDURE bilan IS
    BEGIN
        IF v_ecarts > 0 THEN
            RAISE_APPLICATION_ERROR(-20930, 'ECHEC C8 ' || USER || ' : ' || v_ecarts || ' ecart(s) sur ' || v_controles || ' controles');
        END IF;
        DBMS_OUTPUT.PUT_LINE('C8 ' || USER || ' : les ' || v_controles || ' controles sont passes.');
    END;
