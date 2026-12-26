/*
 * c4_outils.sql - objets propres a la demonstration, dans COOP_C4 seulement.
 *   C4_PLACES           vue : capacite, places confirmees, places restantes
 *   C4_RESERVATIONS     vue : commandes creees par les sessions A et B
 *   C4_OUTILS           identite, points de rendez-vous, observation, nettoyage
 *   C4_SANS_PROTECTION  variante volontairement non protegee
 */
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

CREATE OR REPLACE VIEW C4_PLACES AS
SELECT p.id_panier, s.ville, p.capacite,
       (SELECT NVL(SUM(c.nb_places), 0) FROM COMMANDE c
         WHERE c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE') AS confirmees,
       p.capacite - (SELECT NVL(SUM(c.nb_places), 0) FROM COMMANDE c
         WHERE c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE') AS restantes
  FROM PANIER p JOIN SITE s ON s.id_site = p.id_site;

CREATE OR REPLACE VIEW C4_RESERVATIONS AS
SELECT c.id_commande, c.id_groupe, x.nom_source AS client, c.id_panier, c.nb_places, c.statut
  FROM COMMANDE c JOIN CLIENT_SOURCE x ON x.id_client_source = c.id_client_source
 WHERE c.id_groupe IS NOT NULL;

CREATE OR REPLACE PACKAGE C4_OUTILS AS
    PROCEDURE identite(p_role VARCHAR2);
    -- Points de rendez-vous. Un message DBMS_PIPE est hors transaction : il ne
    -- valide rien et ne prend aucun verrou sur les donnees.
    PROCEDURE signaler(p_point VARCHAR2);
    PROCEDURE attendre(p_point VARCHAR2);
    PROCEDURE vider_points;
    -- Rend la main quand Oracle signale que l'autre session attend celle-ci.
    PROCEDURE observer_attente(p_role VARCHAR2);
    -- Confort de lecture uniquement : la coordination n'en depend pas.
    PROCEDURE pause(p_secondes NUMBER);
    PROCEDURE chrono_debut;
    PROCEDURE chrono_fin;
    PROCEDURE nettoyer;
END C4_OUTILS;
/
CREATE OR REPLACE PACKAGE BODY C4_OUTILS AS
    c_delai CONSTANT PLS_INTEGER := 120;
    g_debut TIMESTAMP;

    PROCEDURE ecrire(p_texte VARCHAR2) IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSTIMESTAMP, 'HH24:MI:SS.FF3') || '  ' || p_texte);
    END;

    PROCEDURE identite(p_role VARCHAR2) IS
        v_serie   NUMBER;
        v_version VARCHAR2(200);
    BEGIN
        DBMS_APPLICATION_INFO.SET_MODULE('C4', p_role);
        DBMS_SESSION.SET_IDENTIFIER('C4_' || p_role);   -- repris par le journal d'audit
        SELECT serial# INTO v_serie FROM V$SESSION
         WHERE sid = SYS_CONTEXT('USERENV', 'SID');
        SELECT banner INTO v_version FROM V$VERSION WHERE ROWNUM = 1;
        DBMS_OUTPUT.PUT_LINE('ROLE ' || p_role
            || ' | compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER')
            || ' | service ' || SYS_CONTEXT('USERENV', 'SERVICE_NAME')
            || ' | SID ' || SYS_CONTEXT('USERENV', 'SID') || ', serie ' || v_serie);
        DBMS_OUTPUT.PUT_LINE(SUBSTR(v_version, 1, 85));
        ecrire('le ' || TO_CHAR(SYSTIMESTAMP, 'DD/MM/YYYY') || ', heure du serveur (UTC'
            || TO_CHAR(SYSTIMESTAMP, 'TZH:TZM') || ')');
    END;

    PROCEDURE signaler(p_point VARCHAR2) IS
    BEGIN
        DBMS_PIPE.PACK_MESSAGE(p_point);
        IF DBMS_PIPE.SEND_MESSAGE('C4_' || p_point, c_delai) <> 0 THEN
            RAISE_APPLICATION_ERROR(-20942, 'Signal ' || p_point || ' non envoye');
        END IF;
        ecrire('signal envoye : ' || p_point);
    END;

    PROCEDURE attendre(p_point VARCHAR2) IS
    BEGIN
        IF DBMS_PIPE.RECEIVE_MESSAGE('C4_' || p_point, c_delai) <> 0 THEN
            RAISE_APPLICATION_ERROR(-20943, 'Signal ' || p_point || ' non recu en '
                || c_delai || ' s : lancer aussi l''autre session');
        END IF;
        ecrire('signal recu   : ' || p_point);
    END;

    PROCEDURE vider_points IS
        TYPE t_noms IS TABLE OF VARCHAR2(20);
        v_noms t_noms := t_noms('A_LU', 'B_LU', 'A_RESERVE', 'B_RESERVE',
                                'A_VALIDE', 'B_VALIDE', 'B_FIN');
    BEGIN
        FOR i IN 1 .. v_noms.COUNT LOOP
            DBMS_PIPE.PURGE('C4_' || v_noms(i));
        END LOOP;
    END;

    PROCEDURE observer_attente(p_role VARCHAR2) IS
        v_moi NUMBER := SYS_CONTEXT('USERENV', 'SID');
    BEGIN
        FOR i IN 1 .. c_delai * 10 LOOP
            FOR s IN (SELECT sid, event FROM V$SESSION
                       WHERE module = 'C4' AND action = p_role
                         AND state = 'WAITING' AND blocking_session = v_moi) LOOP
                ecrire('la session ' || p_role || ' (SID ' || s.sid
                    || ') attend la mienne (SID ' || v_moi || ')');
                DBMS_OUTPUT.PUT_LINE('              evenement Oracle : ' || s.event);
                RETURN;
            END LOOP;
            DBMS_LOCK.SLEEP(0.1);
        END LOOP;
        RAISE_APPLICATION_ERROR(-20944, 'La session ' || p_role || ' n''attend pas');
    END;

    PROCEDURE pause(p_secondes NUMBER) IS
    BEGIN
        DBMS_LOCK.SLEEP(p_secondes);
    END;

    PROCEDURE chrono_debut IS
    BEGIN
        g_debut := SYSTIMESTAMP;
        ecrire('debut de la tentative');
    END;

    PROCEDURE chrono_fin IS
        v_duree INTERVAL DAY TO SECOND := SYSTIMESTAMP - g_debut;
    BEGIN
        ecrire('fin de la tentative, duree '
            || TO_CHAR(EXTRACT(MINUTE FROM v_duree) * 60 + EXTRACT(SECOND FROM v_duree), 'FM990.0')
            || ' s');
    END;

    -- Ne retire que les groupes inscrits au registre, leurs commandes et traces.
    PROCEDURE nettoyer IS
    BEGIN
        FOR g IN (SELECT id_groupe FROM ESSAI_C4_GROUPE) LOOP
            FOR c IN (SELECT id_commande FROM COMMANDE WHERE id_groupe = g.id_groupe) LOOP
                DELETE FROM COMMANDE WHERE id_commande = c.id_commande;
                DELETE FROM AUDIT_COMMANDE WHERE id_commande = c.id_commande;
            END LOOP;
            DELETE FROM GROUPE WHERE id_groupe = g.id_groupe;
            DELETE FROM ESSAI_C4_GROUPE WHERE id_groupe = g.id_groupe;
        END LOOP;
        UPDATE CLIENT_SOURCE SET ville_source = NULL WHERE id_client_source = 2;
        COMMIT;
    END;
END C4_OUTILS;
/
SHOW ERRORS PACKAGE BODY C4_OUTILS

/*
 * Variante volontairement NON PROTEGEE, pour la preuve « avant ».
 * Elle ecrit les memes lignes que le package C2, mais :
 *   - LIRE ne verrouille pas le panier ;
 *   - RESERVER decide avec la valeur lue plus tot, sans relire.
 */
CREATE OR REPLACE PACKAGE C4_SANS_PROTECTION AS
    FUNCTION lire(p_panier NUMBER) RETURN NUMBER;
    PROCEDURE reserver(p_role VARCHAR2, p_client NUMBER, p_panier NUMBER, p_places_lues NUMBER);
END C4_SANS_PROTECTION;
/
CREATE OR REPLACE PACKAGE BODY C4_SANS_PROTECTION AS
    FUNCTION lire(p_panier NUMBER) RETURN NUMBER IS
        v_restantes NUMBER;
    BEGIN
        SELECT restantes INTO v_restantes FROM C4_PLACES WHERE id_panier = p_panier;
        RETURN v_restantes;
    END;

    PROCEDURE reserver(p_role VARCHAR2, p_client NUMBER, p_panier NUMBER, p_places_lues NUMBER) IS
        v_groupe GROUPE.id_groupe%TYPE;
    BEGIN
        IF p_places_lues < 1 THEN
            RAISE_APPLICATION_ERROR(-20945, 'Plus de place');
        END IF;
        INSERT INTO GROUPE (id_groupe) VALUES (SEQ_GROUPE.NEXTVAL)
        RETURNING id_groupe INTO v_groupe;
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, id_groupe,
                              date_commande, nb_places, montant, statut)
        VALUES (SEQ_COMMANDE.NEXTVAL, p_client, p_panier, v_groupe,
                LOCALTIMESTAMP, 1, 10, 'CONFIRMEE');
        INSERT INTO ESSAI_C4_GROUPE (id_groupe, role) VALUES (v_groupe, p_role);
    END;
END C4_SANS_PROTECTION;
/
SHOW ERRORS PACKAGE BODY C4_SANS_PROTECTION
DECLARE
    v_invalides NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_invalides FROM USER_OBJECTS WHERE status <> 'VALID';
    IF v_invalides > 0 THEN
        RAISE_APPLICATION_ERROR(-20946, v_invalides || ' objet(s) invalide(s) dans COOP_C4');
    END IF;
END;
/
PROMPT OK : outils et variante non protegee installes.
