/*
 * c4_controler.sql <scenario> - troisieme connexion, apres fermeture de A et B :
 * compare l'etat valide a l'attendu, verifie qu'il ne reste ni session, ni
 * transaction, ni verrou, puis nettoie et verifie le retour a l'etat initial.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF LINESIZE 150
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_ecarts PLS_INTEGER := 0;
    v_nb     NUMBER;
    v_ok     BOOLEAN;

    PROCEDURE verifier(p_libelle VARCHAR2, p_attendu NUMBER, p_observe NUMBER) IS
    BEGIN
        IF p_attendu = p_observe THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || p_libelle || ' : ' || p_observe);
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || p_libelle || ' : attendu ' || p_attendu
                || ', observe ' || p_observe);
        END IF;
    END;

    FUNCTION compter(p_requete VARCHAR2) RETURN NUMBER IS
        v NUMBER;
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        RETURN v;
    END;

    PROCEDURE etat(p_angers NUMBER, p_laval NUMBER, p_cmd_a NUMBER, p_cmd_b NUMBER,
                   p_groupes NUMBER) IS
    BEGIN
        verifier('places confirmees a Angers (capacite 5)', p_angers,
            compter('SELECT confirmees FROM C4_PLACES WHERE id_panier = 101'));
        verifier('places confirmees a Laval (capacite 5)', p_laval,
            compter('SELECT confirmees FROM C4_PLACES WHERE id_panier = 102'));
        verifier('commandes validees par A', p_cmd_a,
            compter('SELECT COUNT(*) FROM COMMANDE WHERE id_client_source = 1'));
        verifier('commandes validees par B', p_cmd_b,
            compter('SELECT COUNT(*) FROM COMMANDE WHERE id_client_source = 2'));
        verifier('groupes', p_groupes, compter('SELECT COUNT(*) FROM GROUPE'));
        verifier('groupes sans commande', 0, compter('SELECT COUNT(*) FROM GROUPE g WHERE NOT EXISTS
            (SELECT 1 FROM COMMANDE c WHERE c.id_groupe = g.id_groupe)'));
        verifier('traces INSERT de A', p_cmd_a, compter('SELECT COUNT(*) FROM AUDIT_COMMANDE
            WHERE operation = ''INSERT'' AND utilisateur_appli = ''C4_A'''));
        verifier('traces INSERT de B', p_cmd_b, compter('SELECT COUNT(*) FROM AUDIT_COMMANDE
            WHERE operation = ''INSERT'' AND utilisateur_appli = ''C4_B'''));
        verifier('traces en tout', p_cmd_a + p_cmd_b, compter('SELECT COUNT(*) FROM AUDIT_COMMANDE'));
    END;
BEGIN
    CASE '&1'
        WHEN 'avant'      THEN etat(6, 0, 1, 1, 2);   -- depassement attendu : 6 > 5
        WHEN 'apres'      THEN etat(5, 1, 2, 0, 1);
        WHEN 'annulation' THEN etat(5, 1, 0, 2, 1);
        WHEN 'delai'      THEN etat(5, 1, 2, 0, 1);
        WHEN 'trigger'    THEN etat(5, 0, 1, 0, 1);
    END CASE;
    -- L'operation anterieure de B n'est validee que si B a fait COMMIT.
    verifier('operation anterieure de B validee', CASE '&1' WHEN 'annulation' THEN 1 ELSE 0 END,
        compter('SELECT COUNT(*) FROM CLIENT_SOURCE WHERE ville_source IS NOT NULL'));

    FOR i IN 1 .. 50 LOOP   -- la fermeture d'une session n'est pas instantanee
        v_nb := compter('SELECT COUNT(*) FROM V$SESSION WHERE username = ''COOP_C4''
                         AND sid <> SYS_CONTEXT(''USERENV'', ''SID'')');
        EXIT WHEN v_nb = 0;
        DBMS_LOCK.SLEEP(0.1);
    END LOOP;
    verifier('autres sessions COOP_C4 ouvertes', 0, v_nb);
    verifier('transactions COOP_C4 en cours', 0, compter('SELECT COUNT(*) FROM V$TRANSACTION t
        JOIN V$SESSION s ON s.taddr = t.addr WHERE s.username = ''COOP_C4'''));
    verifier('objets COOP_C4 verrouilles', 0, compter('SELECT COUNT(*) FROM V$LOCKED_OBJECT
        WHERE oracle_username = ''COOP_C4'''));

    C4_OUTILS.nettoyer;
    verifier('apres nettoyage : places a Angers', 4,
        compter('SELECT confirmees FROM C4_PLACES WHERE id_panier = 101'));
    verifier('apres nettoyage : lignes restantes (la commande initiale)', 1,
        compter('SELECT (SELECT COUNT(*) FROM COMMANDE) + (SELECT COUNT(*) FROM GROUPE)
            + (SELECT COUNT(*) FROM AUDIT_COMMANDE) + (SELECT COUNT(*) FROM ESSAI_C4_GROUPE)
            + (SELECT COUNT(*) FROM CLIENT_SOURCE WHERE ville_source IS NOT NULL)
              FROM DUAL'));
    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20948, 'ECHEC C4 &1 : ' || v_ecarts || ' ecart(s)');
    END IF;
END;
/
EXIT
