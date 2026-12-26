/*
 * c3_capacite_test.sql - scenarios A a L de C3 : capacite des paniers.
 *
 * Prerequis : donnees chargees et C1-C2 installes. Avec C3 installe
 * (sql/06_transactions/08_installer_c3.sql), tout doit passer. Sans C3, le meme
 * script montre les refus a tort du trigger initial et finit en erreur.
 *
 * Chaque scenario compare un resultat attendu au resultat lu dans les tables.
 * Un ecart est compte sans arreter le script ; le nettoyage a toujours lieu,
 * puis le script echoue s'il y a eu un ecart. Les commandes d'essai prennent
 * leur identifiant dans SEQ_COMMANDE. Les paniers historiques ne sont modifies
 * que dans des transactions annulees.
 *
 * Portee : une seule session. La concurrence n'est pas testee ici.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 180
SET TAB OFF
SET FEEDBACK OFF
SET TRIMSPOOL ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

VARIABLE etat_avant VARCHAR2(400)
VARIABLE etat_essai VARCHAR2(400)
VARIABLE etat_apres VARCHAR2(400)
VARIABLE surres_avant VARCHAR2(100)
VARIABLE surres_apres VARCHAR2(100)
VARIABLE ecarts NUMBER
VARIABLE controles NUMBER
EXEC :ecarts := 0; :controles := 0;
@@c1_c2_etat.sql etat_avant
BEGIN
    SELECT COUNT(*) || ' paniers, ' || SUM(exces) || ' places en exces, empreinte '
           || SUM(ORA_HASH(id_panier || '|' || exces))
      INTO :surres_avant
      FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
              FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
             WHERE c.statut = 'CONFIRMEE'
             GROUP BY p.id_panier, p.capacite
            HAVING SUM(c.nb_places) > p.capacite);
    DBMS_OUTPUT.PUT_LINE('Sur-reservations historiques : ' || :surres_avant);
END;
/
@@c1_c2_jeu_essai.sql

DECLARE
    -- Paniers d'essai : capacites 10, 5 et 3.
    c_angers CONSTANT NUMBER := 9000000000002;
    c_laval  CONSTANT NUMBER := 9000000000003;
    c_mans   CONSTANT NUMBER := 9000000000004;
    c_client CONSTANT NUMBER := 9000000000001;
    c_date   CONSTANT TIMESTAMP := TIMESTAMP '2030-05-01 09:00:00';
    c_ancien CONSTANT TIMESTAMP := TIMESTAMP '2020-01-01 09:00:00';

    -- Un panier historique en sur-reservation et des commandes choisies dedans.
    TYPE t_hist IS RECORD (
        id_panier  NUMBER,
        exces      NUMBER,
        cmd_petite NUMBER,   -- confirmee, plus petite quantite
        cmd_multi  NUMBER,   -- confirmee, au moins 2 places
        cmd_autre  NUMBER,   -- confirmee, differente de cmd_multi
        cmd_annul  NUMBER    -- annulee, ou NULL
    );
    TYPE t_hists IS TABLE OF t_hist;
    v_hist t_hists;

    v_code PLS_INTEGER;
    v_a NUMBER; v_b NUMBER; v_c NUMBER;
    v_n NUMBER; v_m NUMBER; v_x NUMBER; v_y NUMBER;
    v_refus NUMBER; v_ok NUMBER; v_reste NUMBER; v_total NUMBER;

    PROCEDURE verifier(p_libelle VARCHAR2, p_ok BOOLEAN, p_observe VARCHAR2) IS
    BEGIN
        :controles := :controles + 1;
        IF p_ok THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || p_libelle || ' : ' || p_observe);
        ELSE
            :ecarts := :ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || p_libelle || ' : ' || p_observe);
        END IF;
    END;

    FUNCTION places(p_panier NUMBER) RETURN NUMBER IS
        v NUMBER;
    BEGIN
        SELECT NVL(SUM(nb_places), 0) INTO v FROM COMMANDE
         WHERE id_panier = p_panier AND statut = 'CONFIRMEE';
        RETURN v;
    END;

    FUNCTION traces(p_commande NUMBER, p_operation VARCHAR2 DEFAULT NULL) RETURN NUMBER IS
        v NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v FROM AUDIT_COMMANDE
         WHERE id_commande = p_commande AND operation = NVL(p_operation, operation);
        RETURN v;
    END;

    FUNCTION nouvel_id RETURN NUMBER IS
        v NUMBER;
    BEGIN
        SELECT SEQ_COMMANDE.NEXTVAL INTO v FROM DUAL;
        RETURN v;
    END;

    -- Les fonctions suivantes rendent 0 en cas de succes, sinon le code d'erreur.
    FUNCTION inserer(p_id NUMBER, p_panier NUMBER, p_places NUMBER,
                     p_statut VARCHAR2 DEFAULT 'CONFIRMEE',
                     p_date TIMESTAMP DEFAULT TIMESTAMP '2030-05-01 09:00:00')
        RETURN PLS_INTEGER IS
    BEGIN
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                              nb_places, montant, statut)
        VALUES (p_id, c_client, p_panier, p_date, p_places, 0, p_statut);
        RETURN 0;
    EXCEPTION WHEN OTHERS THEN RETURN SQLCODE;
    END;

    FUNCTION changer_statut(p_id NUMBER, p_statut VARCHAR2) RETURN PLS_INTEGER IS
    BEGIN
        UPDATE COMMANDE SET statut = p_statut WHERE id_commande = p_id;
        RETURN 0;
    EXCEPTION WHEN OTHERS THEN RETURN SQLCODE;
    END;

    FUNCTION varier_places(p_id NUMBER, p_ecart NUMBER) RETURN PLS_INTEGER IS
    BEGIN
        UPDATE COMMANDE SET nb_places = nb_places + p_ecart WHERE id_commande = p_id;
        RETURN 0;
    EXCEPTION WHEN OTHERS THEN RETURN SQLCODE;
    END;

    FUNCTION deplacer(p_id NUMBER, p_panier NUMBER) RETURN PLS_INTEGER IS
    BEGIN
        UPDATE COMMANDE SET id_panier = p_panier WHERE id_commande = p_id;
        RETURN 0;
    EXCEPTION WHEN OTHERS THEN RETURN SQLCODE;
    END;

    PROCEDURE titre(p VARCHAR2) IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== ' || p || ' ===');
    END;
BEGIN
    SELECT h.id_panier, h.exces, h.cmd_petite, h.cmd_multi,
           (SELECT MIN(x.id_commande) FROM COMMANDE x
             WHERE x.id_panier = h.id_panier AND x.statut = 'CONFIRMEE'
               AND x.id_commande <> h.cmd_multi),
           (SELECT MIN(x.id_commande) FROM COMMANDE x
             WHERE x.id_panier = h.id_panier AND x.statut = 'ANNULEE')
      BULK COLLECT INTO v_hist
      FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces,
                   MIN(c.id_commande) KEEP (DENSE_RANK FIRST ORDER BY c.nb_places) AS cmd_petite,
                   MIN(c.id_commande) KEEP (DENSE_RANK LAST ORDER BY c.nb_places) AS cmd_multi
              FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
             WHERE c.statut = 'CONFIRMEE'
             GROUP BY p.id_panier, p.capacite
            HAVING SUM(c.nb_places) > p.capacite) h
     ORDER BY h.id_panier;
    v_total := v_hist.COUNT;
    IF v_total = 0 THEN
        RAISE_APPLICATION_ERROR(-20960, 'Aucun panier en sur-reservation : charger le jeu fourni');
    END IF;

    titre('A, B, C. Reservation : places libres, capacite exacte, une de trop');
    v_a := nouvel_id; v_b := nouvel_id; v_c := nouvel_id;
    v_code := inserer(v_a, c_mans, 2);
    verifier('A 2 places sur 3', v_code = 0 AND places(c_mans) = 2 AND traces(v_a) = 1,
             'code ' || v_code || ', places ' || places(c_mans) || ', traces ' || traces(v_a));
    v_code := inserer(v_b, c_mans, 1);
    verifier('B capacite atteinte exactement', v_code = 0 AND places(c_mans) = 3,
             'code ' || v_code || ', places ' || places(c_mans));
    v_code := inserer(v_c, c_mans, 1);
    COMMIT;  -- l'absence de trace est verifiee apres validation
    SELECT COUNT(*) INTO v_n FROM COMMANDE WHERE id_commande = v_c;
    verifier('C une place de plus refusee',
             v_code = -20003 AND v_n = 0 AND traces(v_c) = 0 AND places(c_mans) = 3,
             'code ' || v_code || ', commande ' || v_n || ', traces ' || traces(v_c)
             || ', places ' || places(c_mans));

    titre('D. Annulation sur chaque panier historique en sur-reservation');
    v_ok := 0; v_reste := 0;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        SELECT nb_places INTO v_m FROM COMMANDE WHERE id_commande = v_hist(i).cmd_petite;
        IF changer_statut(v_hist(i).cmd_petite, 'ANNULEE') = 0
           AND places(v_hist(i).id_panier) = v_n - v_m
           AND traces(v_hist(i).cmd_petite, 'UPDATE') = 1 THEN
            v_ok := v_ok + 1;
            IF v_hist(i).exces > v_m THEN v_reste := v_reste + 1; END IF;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('D annulations acceptees', v_ok = v_total AND v_reste > 0,
             v_ok || '/' || v_total || ', dont ' || v_reste || ' panier(s) encore au-dessus de la capacite');

    titre('E, F. Diminution puis augmentation sur ces memes paniers');
    v_ok := 0; v_reste := 0;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        IF varier_places(v_hist(i).cmd_multi, -1) = 0
           AND places(v_hist(i).id_panier) = v_n - 1 THEN
            v_ok := v_ok + 1;
            IF v_hist(i).exces > 1 THEN v_reste := v_reste + 1; END IF;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('E diminutions acceptees', v_ok = v_total AND v_reste > 0,
             v_ok || '/' || v_total || ', dont ' || v_reste || ' panier(s) encore au-dessus de la capacite');

    v_refus := 0;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        IF varier_places(v_hist(i).cmd_multi, 1) = -20003
           AND places(v_hist(i).id_panier) = v_n THEN
            v_refus := v_refus + 1;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('F augmentations refusees', v_refus = v_total, v_refus || '/' || v_total);

    -- Une baisse n'ouvre pas de droit a remonter au-dessus de la capacite.
    v_refus := 0; v_n := 0;
    FOR i IN 1 .. v_total LOOP
        IF v_hist(i).exces >= 2 THEN
            v_n := v_n + 1;
            IF varier_places(v_hist(i).cmd_multi, -1) = 0
               AND varier_places(v_hist(i).cmd_multi, 1) = -20003 THEN
                v_refus := v_refus + 1;
            END IF;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('F2 baisse acceptee puis remontee refusee', v_refus = v_n AND v_n > 0,
             v_refus || '/' || v_n);

    titre('G. Passage ANNULEE vers CONFIRMEE');
    v_a := nouvel_id; v_b := nouvel_id; v_c := nouvel_id;
    v_n := inserer(v_a, c_laval, 3);
    v_n := v_n + inserer(v_b, c_laval, 2, 'ANNULEE');
    v_n := v_n + inserer(v_c, c_laval, 1, 'ANNULEE');
    v_code := changer_statut(v_b, 'CONFIRMEE');
    verifier('G1 places disponibles', v_n = 0 AND v_code = 0 AND places(c_laval) = 5,
             'code ' || v_code || ', places ' || places(c_laval) || '/5');
    v_code := changer_statut(v_c, 'CONFIRMEE');
    SELECT COUNT(*) INTO v_n FROM COMMANDE WHERE id_commande = v_c AND statut = 'ANNULEE';
    verifier('G2 panier plein', v_code = -20003 AND v_n = 1 AND places(c_laval) = 5
                                AND traces(v_c, 'UPDATE') = 0,
             'code ' || v_code || ', toujours ANNULEE ' || v_n || ', places ' || places(c_laval) || '/5');
    v_refus := 0; v_n := 0;
    FOR i IN 1 .. v_total LOOP
        IF v_hist(i).cmd_annul IS NOT NULL THEN
            v_n := v_n + 1;
            IF changer_statut(v_hist(i).cmd_annul, 'CONFIRMEE') = -20003 THEN
                v_refus := v_refus + 1;
            END IF;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('G3 paniers historiques, refus', v_refus = v_n AND v_n > 0, v_refus || '/' || v_n);

    titre('H. Commande ANNULEE sur un panier historique en sur-reservation');
    v_ok := 0; v_m := 0;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        v_a := nouvel_id;
        IF inserer(v_a, v_hist(i).id_panier, 2, 'ANNULEE', c_ancien) = 0
           AND places(v_hist(i).id_panier) = v_n THEN
            v_ok := v_ok + 1;
            IF varier_places(v_a, 5) = 0 AND places(v_hist(i).id_panier) = v_n THEN
                v_m := v_m + 1;
            END IF;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('H1 insertion acceptee', v_ok = v_total, v_ok || '/' || v_total);
    verifier('H2 changement de quantite accepte', v_m = v_total, v_m || '/' || v_total);

    titre('I. Changement de panier');
    v_a := nouvel_id;
    v_n := inserer(v_a, c_angers, 2);
    v_code := deplacer(v_a, c_laval);
    verifier('I1 destination disponible',
             v_n = 0 AND v_code = 0 AND places(c_angers) = 0 AND places(c_laval) = 2,
             'code ' || v_code || ', Angers ' || places(c_angers) || ', Laval ' || places(c_laval));
    v_code := deplacer(v_a, c_mans);
    SELECT COUNT(*) INTO v_n FROM COMMANDE
     WHERE id_commande = v_a AND id_panier = c_laval AND nb_places = 2 AND statut = 'CONFIRMEE';
    verifier('I2 destination pleine, aucun changement partiel',
             v_code = -20003 AND v_n = 1 AND places(c_laval) = 2 AND places(c_mans) = 3
             AND traces(v_a, 'UPDATE') = 1,
             'code ' || v_code || ', commande intacte ' || v_n || ', Laval ' || places(c_laval)
             || ', Le Mans ' || places(c_mans) || ', traces UPDATE ' || traces(v_a, 'UPDATE'));
    ROLLBACK;
    v_a := nouvel_id;
    v_n := inserer(v_a, c_angers, 1, 'CONFIRMEE', c_ancien);
    v_refus := 0; v_ok := 0;
    FOR i IN 1 .. v_total LOOP
        IF deplacer(v_a, v_hist(i).id_panier) = -20003 THEN v_refus := v_refus + 1; END IF;
    END LOOP;
    v_m := places(c_angers);
    verifier('I3 vers un panier historique, refus', v_refus = v_total AND v_m = 1,
             v_refus || '/' || v_total || ', Angers ' || v_m);
    ROLLBACK;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        SELECT nb_places INTO v_m FROM COMMANDE WHERE id_commande = v_hist(i).cmd_petite;
        IF deplacer(v_hist(i).cmd_petite, c_angers) = 0
           AND places(v_hist(i).id_panier) = v_n - v_m AND places(c_angers) = v_m THEN
            v_ok := v_ok + 1;
        END IF;
        ROLLBACK;
    END LOOP;
    verifier('I4 depuis un panier historique, places liberees', v_ok = v_total, v_ok || '/' || v_total);

    v_ok := 0;
    v_a := nouvel_id;
    v_n := inserer(v_a, c_angers, 1, 'CONFIRMEE', c_ancien);
    FOR i IN 1 .. v_total LOOP
        v_m := places(v_hist(i).id_panier);
        SAVEPOINT avant_deplacement;
        BEGIN
            UPDATE COMMANDE SET id_panier = v_hist(i).id_panier, statut = 'ANNULEE'
             WHERE id_commande = v_a;
            IF places(v_hist(i).id_panier) = v_m AND places(c_angers) = 0 THEN
                v_ok := v_ok + 1;
            END IF;
        EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -20003 THEN RAISE; END IF;
        END;
        ROLLBACK TO SAVEPOINT avant_deplacement;
    END LOOP;
    ROLLBACK;
    verifier('I5 deplacee et annulee vers un panier historique', v_n = 0 AND v_ok = v_total,
             v_ok || '/' || v_total);

    titre('J. Instructions portant sur plusieurs lignes');
    BEGIN
        v_code := 0;
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                              nb_places, montant, statut)
        SELECT SEQ_COMMANDE.NEXTVAL, c_client, c_laval, c_date, 2, 0, 'CONFIRMEE'
          FROM (SELECT LEVEL FROM DUAL CONNECT BY LEVEL <= 3);
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier('J1 INSERT 3 x 2 places pour 5', v_code = -20003 AND places(c_laval) = 0,
             'code ' || v_code || ', places ' || places(c_laval));
    ROLLBACK;

    BEGIN
        v_code := 0;
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                              nb_places, montant, statut)
        SELECT SEQ_COMMANDE.NEXTVAL, c_client, c_laval, c_date, n, 0, 'CONFIRMEE'
          FROM (SELECT LEVEL + 1 AS n FROM DUAL CONNECT BY LEVEL <= 2);
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier('J2 INSERT 2 + 3 places pour 5', v_code = 0 AND places(c_laval) = 5,
             'code ' || v_code || ', places ' || places(c_laval));
    ROLLBACK;

    v_ok := 0; v_refus := 0; v_m := 0;
    FOR i IN 1 .. v_total LOOP
        v_x := v_hist(i).cmd_multi; v_y := v_hist(i).cmd_autre;
        v_n := places(v_hist(i).id_panier);
        BEGIN  -- neutre : une place passe d'une commande a l'autre
            UPDATE COMMANDE SET nb_places = nb_places + CASE id_commande WHEN v_x THEN -1 ELSE 1 END
             WHERE id_commande IN (v_x, v_y);
            IF places(v_hist(i).id_panier) = v_n THEN v_ok := v_ok + 1; END IF;
        EXCEPTION WHEN OTHERS THEN IF SQLCODE <> -20003 THEN RAISE; END IF;
        END;
        ROLLBACK;
        BEGIN  -- hausse nette d'une place, avec une baisse dans la meme instruction
            UPDATE COMMANDE SET nb_places = nb_places + CASE id_commande WHEN v_x THEN -1 ELSE 2 END
             WHERE id_commande IN (v_x, v_y);
        EXCEPTION WHEN OTHERS THEN
            IF SQLCODE <> -20003 THEN RAISE; END IF;
            IF places(v_hist(i).id_panier) = v_n THEN v_refus := v_refus + 1; END IF;
        END;
        ROLLBACK;
    END LOOP;
    verifier('J3 UPDATE neutre (-1, +1) sur panier historique', v_ok = v_total, v_ok || '/' || v_total);
    verifier('J4 UPDATE en hausse nette (-1, +2), refus', v_refus = v_total, v_refus || '/' || v_total);

    BEGIN  -- une seule instruction : la premiere commande confirmee de chaque panier
        v_code := 0; v_n := 0;
        UPDATE COMMANDE SET statut = 'ANNULEE'
         WHERE id_commande IN (
               SELECT MIN(c.id_commande) KEEP (DENSE_RANK FIRST ORDER BY c.nb_places)
                 FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
                WHERE c.statut = 'CONFIRMEE'
                GROUP BY p.id_panier, p.capacite
               HAVING SUM(c.nb_places) > p.capacite);
        v_n := SQL%ROWCOUNT;
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    ROLLBACK;
    verifier('J5 UPDATE annulant une commande sur chaque panier', v_code = 0 AND v_n = v_total,
             'code ' || v_code || ', lignes ' || v_n || '/' || v_total);

    v_a := nouvel_id; v_b := nouvel_id;
    v_n := inserer(v_a, c_angers, 1) + inserer(v_b, c_laval, 1);
    BEGIN
        v_code := 0;
        UPDATE COMMANDE SET nb_places = 6 WHERE id_commande IN (v_a, v_b);
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier('J6 deux paniers, un seul depasse : tout est refuse',
             v_n = 0 AND v_code = -20003 AND places(c_angers) = 1 AND places(c_laval) = 1,
             'code ' || v_code || ', Angers ' || places(c_angers) || ', Laval ' || places(c_laval));
    ROLLBACK;

    v_a := nouvel_id; v_b := nouvel_id; v_c := nouvel_id;
    v_n := inserer(v_a, c_laval, 2) + inserer(v_b, c_laval, 3);
    SELECT MIN(id_commande) INTO v_x FROM COMMANDE WHERE id_panier = c_mans AND nb_places = 2;
    BEGIN
        v_code := 0;
        UPDATE COMMANDE SET id_panier = CASE id_commande WHEN v_a THEN c_mans ELSE c_laval END
         WHERE id_commande IN (v_a, v_x);
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    SELECT COUNT(*) INTO v_m FROM COMMANDE
     WHERE (id_commande = v_a AND id_panier = c_mans) OR (id_commande = v_x AND id_panier = c_laval);
    verifier('J7 echange entre deux paniers pleins',
             v_n = 0 AND v_code = 0 AND v_m = 2 AND places(c_laval) = 5 AND places(c_mans) = 3,
             'code ' || v_code || ', deplacees ' || v_m || '/2, Laval ' || places(c_laval)
             || ', Le Mans ' || places(c_mans));
    ROLLBACK;

    v_a := nouvel_id; v_b := nouvel_id;
    v_n := inserer(v_a, c_laval, 4);
    BEGIN
        v_code := 0;
        MERGE INTO COMMANDE d
        USING (SELECT v_a AS id FROM DUAL UNION ALL SELECT v_b FROM DUAL) s
           ON (d.id_commande = s.id)
         WHEN MATCHED THEN UPDATE SET d.nb_places = d.nb_places + 1
         WHEN NOT MATCHED THEN
              INSERT (id_commande, id_client_source, id_panier, date_commande,
                      nb_places, montant, statut)
              VALUES (s.id, c_client, c_laval, c_date, 1, 0, 'CONFIRMEE');
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier('J8 MERGE, 4 + 1 modifiee + 1 inseree pour 5',
             v_n = 0 AND v_code = -20003 AND places(c_laval) = 4,
             'code ' || v_code || ', places ' || places(c_laval));
    ROLLBACK;

    -- Oracle tient l'etat du trigger separement pour les parties UPDATE et INSERT
    -- d'un MERGE. Sur un panier plein, l'operation neutre passe quand meme.
    v_a := nouvel_id; v_b := nouvel_id;
    v_n := inserer(v_a, c_laval, 5);
    BEGIN
        v_code := 0;
        MERGE INTO COMMANDE d
        USING (SELECT v_a AS id FROM DUAL UNION ALL SELECT v_b FROM DUAL) s
           ON (d.id_commande = s.id)
         WHEN MATCHED THEN UPDATE SET d.nb_places = d.nb_places - 1
         WHEN NOT MATCHED THEN
              INSERT (id_commande, id_client_source, id_panier, date_commande,
                      nb_places, montant, statut)
              VALUES (s.id, c_client, c_laval, c_date, 1, 0, 'CONFIRMEE');
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier('J9 MERGE neutre (-1, +1) sur panier plein',
             v_n = 0 AND v_code = 0 AND places(c_laval) = 5,
             'code ' || v_code || ', places ' || places(c_laval));
    ROLLBACK;

    -- Limite connue : le meme MERGE neutre est refuse sur un panier deja
    -- au-dessus de sa capacite. Refus prudent, jamais un depassement accepte.
    v_a := nouvel_id;
    v_x := v_hist(1).cmd_multi; v_y := v_hist(1).id_panier;
    v_n := places(v_y);
    BEGIN
        v_code := 0;
        MERGE INTO COMMANDE d
        USING (SELECT v_x AS id FROM DUAL UNION ALL SELECT v_a FROM DUAL) s
           ON (d.id_commande = s.id)
         WHEN MATCHED THEN UPDATE SET d.nb_places = d.nb_places - 1
         WHEN NOT MATCHED THEN
              INSERT (id_commande, id_client_source, id_panier, date_commande,
                      nb_places, montant, statut)
              VALUES (s.id, c_client, v_y, c_ancien, 1, 0, 'CONFIRMEE');
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    DBMS_OUTPUT.PUT_LINE('INFO  J10 MERGE neutre sur panier historique (limite documentee) : code '
        || v_code || ', places ' || v_n || ' -> ' || places(v_y));
    ROLLBACK;

    titre('K. Suppression d''une commande confirmee');
    SELECT MIN(id_commande) INTO v_a FROM COMMANDE WHERE id_panier = c_mans AND nb_places = 1;
    DELETE FROM COMMANDE WHERE id_commande = v_a;
    SELECT COUNT(*) INTO v_n FROM AUDIT_COMMANDE
     WHERE id_commande = v_a AND operation = 'DELETE' AND ancien_statut = 'CONFIRMEE'
       AND ancien_nb_places = 1 AND ancien_id_panier = c_mans AND nouveau_statut IS NULL;
    verifier('K1 place liberee et trace DELETE', places(c_mans) = 2 AND v_n = 1,
             'places ' || places(c_mans) || ', traces ' || v_n);
    v_b := nouvel_id;
    v_code := inserer(v_b, c_mans, 1);
    verifier('K2 place liberee reutilisable', v_code = 0 AND places(c_mans) = 3,
             'code ' || v_code || ', places ' || places(c_mans));
    ROLLBACK;
    v_ok := 0;
    FOR i IN 1 .. v_total LOOP
        v_n := places(v_hist(i).id_panier);
        SELECT nb_places INTO v_m FROM COMMANDE WHERE id_commande = v_hist(i).cmd_petite;
        DELETE FROM COMMANDE WHERE id_commande = v_hist(i).cmd_petite;
        IF places(v_hist(i).id_panier) = v_n - v_m
           AND traces(v_hist(i).cmd_petite, 'DELETE') = 1 THEN
            v_ok := v_ok + 1;
        END IF;
    END LOOP;
    ROLLBACK;
    verifier('K3 suppression sur panier historique', v_ok = v_total, v_ok || '/' || v_total);
END;
/

@@c1_c2_etat.sql etat_essai
DECLARE
    v_panier NUMBER;
    v_cmd    NUMBER;
    v_lignes NUMBER;
    v_traces NUMBER;
    v_id     NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '=== L. ROLLBACK ===');
    SELECT MIN(id_panier) KEEP (DENSE_RANK FIRST ORDER BY exces, id_panier) INTO v_panier
      FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
              FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
             WHERE c.statut = 'CONFIRMEE'
             GROUP BY p.id_panier, p.capacite
            HAVING SUM(c.nb_places) > p.capacite);
    -- Sur-reservation la plus faible : l'annulation de la plus grosse commande la
    -- resorbe, donc elle est acceptee avec ou sans C3.
    SELECT MIN(id_commande) KEEP (DENSE_RANK LAST ORDER BY nb_places) INTO v_cmd
      FROM COMMANDE WHERE id_panier = v_panier AND statut = 'CONFIRMEE';
    UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = v_cmd;
    v_lignes := SQL%ROWCOUNT;
    DELETE FROM COMMANDE WHERE id_commande = v_cmd;
    v_lignes := v_lignes + SQL%ROWCOUNT;
    SELECT SEQ_COMMANDE.NEXTVAL INTO v_id FROM DUAL;
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                          nb_places, montant, statut)
    VALUES (v_id, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 1, 0, 'CONFIRMEE');
    v_lignes := v_lignes + SQL%ROWCOUNT;
    SELECT COUNT(*) INTO v_traces FROM AUDIT_COMMANDE WHERE id_commande IN (v_cmd, v_id);
    DBMS_OUTPUT.PUT_LINE('Avant ROLLBACK : ' || v_lignes || ' operations, ' || v_traces || ' traces');
    ROLLBACK;
    :controles := :controles + 1;
    IF v_lignes <> 3 OR v_traces <> 3 THEN
        :ecarts := :ecarts + 1;
        DBMS_OUTPUT.PUT_LINE('ECART L operations ou traces manquantes avant ROLLBACK');
    END IF;
END;
/
@@c1_c2_etat.sql etat_apres
BEGIN
    IF :etat_essai = :etat_apres THEN
        DBMS_OUTPUT.PUT_LINE('OK    L commandes, quantites, statuts et traces identiques apres ROLLBACK');
    ELSE
        :ecarts := :ecarts + 1;
        DBMS_OUTPUT.PUT_LINE('ECART L ' || :etat_essai || ' / ' || :etat_apres);
    END IF;
END;
/

PROMPT
PROMPT === Nettoyage et retour a l'etat initial ===
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
BEGIN
    SELECT COUNT(*) || ' paniers, ' || SUM(exces) || ' places en exces, empreinte '
           || SUM(ORA_HASH(id_panier || '|' || exces))
      INTO :surres_apres
      FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
              FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
             WHERE c.statut = 'CONFIRMEE'
             GROUP BY p.id_panier, p.capacite
            HAVING SUM(c.nb_places) > p.capacite);
    DBMS_OUTPUT.PUT_LINE('Avant : ' || :etat_avant);
    DBMS_OUTPUT.PUT_LINE('Apres : ' || :etat_apres);
    DBMS_OUTPUT.PUT_LINE('Sur-reservations : ' || :surres_apres);
    IF :etat_avant <> :etat_apres OR :surres_avant <> :surres_apres THEN
        RAISE_APPLICATION_ERROR(-20961, 'ECHEC : la base differe de l''etat initial');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : etat initial retrouve.');
    IF :ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20962, 'ECHEC C3 : ' || :ecarts || ' ecart(s) sur '
            || :controles || ' controles');
    END IF;
    DBMS_OUTPUT.PUT_LINE('C3 : les ' || :controles || ' controles sont passes.');
END;
/
