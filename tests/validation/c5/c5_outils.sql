/*
 * c5_outils.sql - objets de test, dans COOP_C5 seulement.
 *   C5_PLACES   vue : capacite, places confirmees et restantes par panier
 *   C5_ERREUR   erreur volontaire a la n-ieme ecriture sur COMMANDE
 *   C5_OUTILS   lecture exacte des tables et assertions
 */
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
BEGIN
    IF USER <> 'COOP_C5' THEN
        RAISE_APPLICATION_ERROR(-20935, 'A installer dans le compte jetable COOP_C5 seulement');
    END IF;
END;
/
CREATE OR REPLACE VIEW C5_PLACES AS
SELECT p.id_panier, s.ville, p.capacite, NVL(SUM(c.nb_places), 0) AS confirmees,
       p.capacite - NVL(SUM(c.nb_places), 0) AS restantes
  FROM PANIER p JOIN SITE s ON s.id_site = p.id_site
  LEFT JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
 GROUP BY p.id_panier, s.ville, p.capacite;

CREATE OR REPLACE PACKAGE C5_ERREUR AS
    -- L'erreur ORA-20930 est levee a la p_rang-ieme ecriture, puis desarmee.
    PROCEDURE armer(p_operation VARCHAR2, p_rang PLS_INTEGER);
    PROCEDURE ecriture(p_operation VARCHAR2);
    -- Ce que la transaction contenait juste avant l'erreur.
    FUNCTION constat RETURN VARCHAR2;
END C5_ERREUR;
/
CREATE OR REPLACE PACKAGE BODY C5_ERREUR AS
    g_operation VARCHAR2(6);
    g_rang      PLS_INTEGER := 0;
    g_constat   VARCHAR2(200);

    PROCEDURE armer(p_operation VARCHAR2, p_rang PLS_INTEGER) IS
    BEGIN
        g_operation := p_operation;
        g_rang := p_rang;
        g_constat := NULL;
    END;

    PROCEDURE ecriture(p_operation VARCHAR2) IS
    BEGIN
        IF g_operation IS NULL OR p_operation <> g_operation THEN RETURN; END IF;
        g_rang := g_rang - 1;
        IF g_rang > 0 THEN RETURN; END IF;
        g_operation := NULL;
        -- A l'insertion, le trigger est au niveau instruction : il peut lire COMMANDE.
        IF p_operation = 'INSERT' THEN
            SELECT 'groupes ' || (SELECT COUNT(*) FROM GROUPE)
                || ', commandes ' || (SELECT COUNT(*) FROM COMMANDE)
                || ', traces ' || (SELECT COUNT(*) FROM AUDIT_COMMANDE)
              INTO g_constat FROM DUAL;
        END IF;
        RAISE_APPLICATION_ERROR(-20930, 'Erreur volontaire du test C5');
    END;

    FUNCTION constat RETURN VARCHAR2 IS BEGIN RETURN g_constat; END;
END C5_ERREUR;
/
CREATE OR REPLACE TRIGGER C5_ERREUR_INSERT
BEFORE INSERT ON COMMANDE
BEGIN
    C5_ERREUR.ecriture('INSERT');
END;
/
CREATE OR REPLACE TRIGGER C5_ERREUR_UPDATE
BEFORE UPDATE ON COMMANDE FOR EACH ROW
BEGIN
    C5_ERREUR.ecriture('UPDATE');
END;
/

CREATE OR REPLACE PACKAGE C5_OUTILS AS
    g_groupe  NUMBER;            -- groupe rendu par le dernier appel
    g_message VARCHAR2(2000);    -- premiere ligne de la derniere erreur
    PROCEDURE connexion;
    -- Contenu complet, ligne par ligne, de GROUPE, COMMANDE et AUDIT_COMMANDE.
    FUNCTION contenu RETURN VARCHAR2;
    FUNCTION compte RETURN VARCHAR2;
    FUNCTION places RETURN VARCHAR2;
    FUNCTION lignes_groupe(p_groupe NUMBER) RETURN VARCHAR2;
    FUNCTION traces_groupe(p_groupe NUMBER, p_operation VARCHAR2) RETURN VARCHAR2;
    -- Demande en preparation, puis appel du package C2. demander rend 0 en cas
    -- de succes, sinon le code exact de l'erreur ; elle ne fait aucun ROLLBACK.
    PROCEDURE nouvelle_demande;
    PROCEDURE ligne(p_client NUMBER, p_panier NUMBER, p_places NUMBER, p_montant NUMBER DEFAULT NULL,
                    p_date TIMESTAMP DEFAULT TIMESTAMP '2030-05-01 09:00:00');
    FUNCTION demander RETURN NUMBER;
    PROCEDURE verifier(p_libelle VARCHAR2, p_attendu VARCHAR2, p_observe VARCHAR2);
    PROCEDURE identique(p_libelle VARCHAR2, p_avant VARCHAR2, p_apres VARCHAR2);
    -- Appelle le package et exige : ce code, ce message, aucune ligne changee.
    PROCEDURE refus(p_libelle VARCHAR2, p_code NUMBER, p_extrait VARCHAR2);
    PROCEDURE bilan(p_partie VARCHAR2);
END C5_OUTILS;
/
CREATE OR REPLACE PACKAGE BODY C5_OUTILS AS
    g_lignes    PKG_COMMANDE_GROUPEE.t_lignes;
    g_controles PLS_INTEGER := 0;
    g_ecarts    PLS_INTEGER := 0;

    PROCEDURE connexion IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE('Compte ' || USER || ', connexion Oracle n. '
            || SYS_CONTEXT('USERENV', 'SESSIONID'));
    END;

    FUNCTION contenu RETURN VARCHAR2 IS
        v_g VARCHAR2(4000); v_c VARCHAR2(4000); v_t VARCHAR2(4000);
    BEGIN
        SELECT LISTAGG(id_groupe, ' ') WITHIN GROUP (ORDER BY id_groupe) INTO v_g FROM GROUPE;
        SELECT LISTAGG(id_commande || ':' || id_client_source || ':' || id_panier || ':' || id_groupe
                       || ':' || nb_places || ':' || montant || ':' || statut, ' ')
               WITHIN GROUP (ORDER BY id_commande) INTO v_c FROM COMMANDE;
        SELECT LISTAGG(id_audit || ':' || operation || ':' || id_commande, ' ')
               WITHIN GROUP (ORDER BY id_audit) INTO v_t FROM AUDIT_COMMANDE;
        RETURN 'G[' || v_g || '] C[' || v_c || '] T[' || v_t || ']';
    END;

    FUNCTION compte RETURN VARCHAR2 IS
        v VARCHAR2(200);
    BEGIN
        SELECT 'groupes ' || (SELECT COUNT(*) FROM GROUPE)
            || ', commandes ' || (SELECT COUNT(*) FROM COMMANDE)
            || ', traces ' || (SELECT COUNT(*) FROM AUDIT_COMMANDE) INTO v FROM DUAL;
        RETURN v;
    END;

    FUNCTION places RETURN VARCHAR2 IS
        v VARCHAR2(400);
    BEGIN
        SELECT LISTAGG(ville || ' ' || confirmees || '/' || capacite, ', ')
               WITHIN GROUP (ORDER BY id_panier) INTO v FROM C5_PLACES;
        RETURN v;
    END;

    FUNCTION lignes_groupe(p_groupe NUMBER) RETURN VARCHAR2 IS
        v VARCHAR2(1000); v_nb NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_nb FROM GROUPE WHERE id_groupe = p_groupe;
        SELECT LISTAGG(s.ville || ' ' || c.nb_places || ' ' || c.statut, ', ')
               WITHIN GROUP (ORDER BY c.id_panier) INTO v
          FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier
          JOIN SITE s ON s.id_site = p.id_site
         WHERE c.id_groupe = p_groupe;
        RETURN v_nb || ' groupe : ' || NVL(v, 'aucune commande');
    END;

    FUNCTION traces_groupe(p_groupe NUMBER, p_operation VARCHAR2) RETURN VARCHAR2 IS
        v VARCHAR2(1000);
    BEGIN
        SELECT LISTAGG(NVL(a.ancien_statut, '-') || ' ' || NVL(TO_CHAR(a.ancien_nb_places), '-') || ' > '
                       || a.nouveau_statut || ' ' || a.nouveau_nb_places, ', ')
               WITHIN GROUP (ORDER BY a.nouvel_id_panier) INTO v
          FROM AUDIT_COMMANDE a
         WHERE a.nouvel_id_groupe = p_groupe AND a.operation = p_operation;
        RETURN NVL(v, 'aucune');
    END;

    PROCEDURE nouvelle_demande IS
    BEGIN
        g_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    END;

    PROCEDURE ligne(p_client NUMBER, p_panier NUMBER, p_places NUMBER, p_montant NUMBER DEFAULT NULL,
                    p_date TIMESTAMP DEFAULT TIMESTAMP '2030-05-01 09:00:00') IS
        n PLS_INTEGER;
    BEGIN
        g_lignes.EXTEND;
        n := g_lignes.LAST;
        g_lignes(n).id_client_source := p_client;
        g_lignes(n).id_panier := p_panier;
        g_lignes(n).nb_places := p_places;
        g_lignes(n).montant := p_montant;
        g_lignes(n).date_commande := p_date;
    END;

    FUNCTION demander RETURN NUMBER IS
    BEGIN
        g_groupe := NULL;
        g_message := NULL;
        PKG_COMMANDE_GROUPEE.passer_commande(g_lignes, g_groupe);
        RETURN 0;
    EXCEPTION
        WHEN OTHERS THEN
            g_message := SUBSTR(SQLERRM, 1, INSTR(SQLERRM || CHR(10), CHR(10)) - 1);
            RETURN SQLCODE;
    END;

    PROCEDURE noter(p_ok BOOLEAN, p_texte VARCHAR2) IS
    BEGIN
        g_controles := g_controles + 1;
        IF NOT p_ok THEN g_ecarts := g_ecarts + 1; END IF;
        DBMS_OUTPUT.PUT_LINE(CASE WHEN p_ok THEN 'OK    ' ELSE 'ECART ' END || p_texte);
    END;

    PROCEDURE verifier(p_libelle VARCHAR2, p_attendu VARCHAR2, p_observe VARCHAR2) IS
    BEGIN
        IF p_attendu = p_observe THEN
            noter(TRUE, p_libelle || ' : ' || p_observe);
        ELSE
            noter(FALSE, p_libelle || ' : attendu <' || p_attendu || '>, observe <' || p_observe || '>');
        END IF;
    END;

    PROCEDURE identique(p_libelle VARCHAR2, p_avant VARCHAR2, p_apres VARCHAR2) IS
    BEGIN
        IF p_avant = p_apres THEN
            noter(TRUE, p_libelle || ' : contenu identique, ligne par ligne');
        ELSE
            noter(FALSE, p_libelle || CHR(10) || '   avant ' || p_avant || CHR(10) || '   apres ' || p_apres);
        END IF;
    END;

    PROCEDURE refus(p_libelle VARCHAR2, p_code NUMBER, p_extrait VARCHAR2) IS
        v_contenu VARCHAR2(32767) := contenu;
        v_places  VARCHAR2(400) := places;
        v_code    NUMBER := demander;
    BEGIN
        DBMS_OUTPUT.PUT_LINE('      ' || NVL(g_message, 'aucune erreur'));
        verifier(p_libelle || ' : code d''erreur', TO_CHAR(p_code), TO_CHAR(v_code));
        noter(INSTR(NVL(g_message, '-'), p_extrait) > 0 AND g_groupe IS NULL,
              p_libelle || ' : message attendu, aucun groupe rendu');
        -- Avant tout ROLLBACK de l'appelant.
        identique(p_libelle || ' : groupes, commandes, traces', v_contenu, contenu);
        verifier(p_libelle || ' : places', v_places, places);
    END;

    PROCEDURE bilan(p_partie VARCHAR2) IS
    BEGIN
        IF g_ecarts > 0 THEN
            RAISE_APPLICATION_ERROR(-20931, 'ECHEC C5 ' || p_partie || ' : ' || g_ecarts
                || ' ecart(s) sur ' || g_controles || ' controles');
        END IF;
        DBMS_OUTPUT.PUT_LINE('C5 ' || p_partie || ' : les ' || g_controles || ' controles sont passes.');
    END;
END C5_OUTILS;
/
DECLARE
    v_invalides NUMBER;
    v_actifs    NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_invalides FROM USER_OBJECTS WHERE status <> 'VALID';
    SELECT COUNT(*) INTO v_actifs FROM USER_TRIGGERS
     WHERE status = 'ENABLED' AND trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE',
           'TRG_PANIER_GARDE', 'TRG_CMD_AUDIT', 'C5_ERREUR_INSERT', 'C5_ERREUR_UPDATE');
    IF v_invalides > 0 OR v_actifs <> 6 THEN
        RAISE_APPLICATION_ERROR(-20936, v_invalides || ' objet(s) invalide(s), ' || v_actifs || '/6 triggers actifs');
    END IF;
END;
/
PROMPT OK : outils de test C5 installes, objets valides, triggers metier actifs.
