/*
 * c1_c2_jeu_essai.sql - jeu d'essai de C1 et C2. Les sites 2, 3 et 4 du jeu
 * fourni sont requis.
 *
 * Une ligne appartient au jeu d'essai si son identifiant ET son marqueur sont
 * ceux definis ci-dessous ; c1_c2_nettoyage.sql applique la meme definition.
 *   PERSONNE       9000000000001, ...002        courriel  test_c1c2_N@example.test
 *   CLIENT_SOURCE  9000000000001, ...002        nom       TEST_C1C2 client N
 *   PANIER         9000000000002, ...003, ...004 libelle  TEST_C1C2 <ville>
 *
 * GROUPE n'a pas de colonne pour porter un marqueur. Les tests inscrivent donc
 * chaque groupe qu'ils creent dans la table ESSAI_C1C2_GROUPE, dans la
 * transaction qui cree le groupe. Cette table est creee ici et retiree par le
 * nettoyage ; elle est reconnue a son nom ET a son commentaire.
 *
 * Si un identifiant prevu est deja pris, le script s'arrete sans rien ecrire.
 */
SET SERVEROUTPUT ON
DECLARE
    v_etrangers NUMBER;
    v_essai     NUMBER;
    v_registre  NUMBER;
    v_table     NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_table
      FROM USER_OBJECTS WHERE object_name = 'ESSAI_C1C2_GROUPE';
    SELECT COUNT(*) INTO v_registre
      FROM USER_TAB_COMMENTS
     WHERE table_name = 'ESSAI_C1C2_GROUPE'
       AND comments = 'Jeu d''essai C1-C2 : groupes crees par les tests';

    -- Identifiants prevus, occupes par des lignes sans le marqueur du jeu.
    -- Les commandes 9000000000101 a 104 et 201 sont inserees par les tests.
    SELECT (SELECT COUNT(*) FROM PERSONNE
             WHERE (id_personne IN (9000000000001, 9000000000002)
                    OR courriel_normalise IN ('test_c1c2_1@example.test', 'test_c1c2_2@example.test'))
               AND NOT (id_personne = 9000000000001
                        AND NVL(courriel_normalise, '-') = 'test_c1c2_1@example.test')
               AND NOT (id_personne = 9000000000002
                        AND NVL(courriel_normalise, '-') = 'test_c1c2_2@example.test'))
         + (SELECT COUNT(*) FROM CLIENT_SOURCE
             WHERE id_client_source IN (9000000000001, 9000000000002)
               AND NOT (id_client_source = 9000000000001 AND NVL(nom_source, '-') = 'TEST_C1C2 client 1')
               AND NOT (id_client_source = 9000000000002 AND NVL(nom_source, '-') = 'TEST_C1C2 client 2'))
         + (SELECT COUNT(*) FROM PANIER
             WHERE id_panier IN (9000000000002, 9000000000003, 9000000000004)
               AND NOT (id_panier = 9000000000002 AND libelle = 'TEST_C1C2 Angers')
               AND NOT (id_panier = 9000000000003 AND libelle = 'TEST_C1C2 Laval')
               AND NOT (id_panier = 9000000000004 AND libelle = 'TEST_C1C2 Le Mans'))
      INTO v_etrangers
      FROM DUAL;

    SELECT (SELECT COUNT(*) FROM PERSONNE
             WHERE id_personne IN (9000000000001, 9000000000002))
         + (SELECT COUNT(*) FROM CLIENT_SOURCE
             WHERE id_client_source IN (9000000000001, 9000000000002))
         + (SELECT COUNT(*) FROM PANIER
             WHERE id_panier IN (9000000000002, 9000000000003, 9000000000004))
      INTO v_essai
      FROM DUAL;

    v_essai := v_essai + v_registre;
    IF v_table > 0 AND v_registre = 0 THEN
        v_etrangers := v_etrangers + 1;     -- objet etranger du meme nom
    END IF;

    -- Sans jeu d'essai en place, toute commande ou trace portant un identifiant
    -- prevu est etrangere elle aussi.
    IF v_etrangers = 0 AND v_essai = 0 THEN
        SELECT (SELECT COUNT(*) FROM COMMANDE
                 WHERE id_commande BETWEEN 9000000000101 AND 9000000000104
                    OR id_commande = 9000000000201)
             + (SELECT COUNT(*) FROM AUDIT_COMMANDE
                 WHERE id_commande BETWEEN 9000000000101 AND 9000000000104
                    OR id_commande = 9000000000201
                    OR ancien_id_panier IN (9000000000002, 9000000000003, 9000000000004)
                    OR nouvel_id_panier IN (9000000000002, 9000000000003, 9000000000004))
          INTO v_etrangers
          FROM DUAL;
    END IF;

    IF v_etrangers > 0 THEN
        RAISE_APPLICATION_ERROR(-20977, 'Collision : ' || v_etrangers
            || ' element(s) etranger(s) utilisent des identifiants du jeu d''essai. '
            || 'Rien n''a ete modifie. Ne supprimez pas ces donnees : '
            || 'executez les tests dans un autre schema.');
    ELSIF v_essai > 0 THEN
        RAISE_APPLICATION_ERROR(-20973,
            'Reste d''un essai C1-C2 interrompu : lancer c1_c2_nettoyage.sql puis recommencer');
    END IF;

    EXECUTE IMMEDIATE 'CREATE TABLE ESSAI_C1C2_GROUPE (id_groupe NUMBER(19,0) PRIMARY KEY)';
    EXECUTE IMMEDIATE q'[COMMENT ON TABLE ESSAI_C1C2_GROUPE IS
        'Jeu d''essai C1-C2 : groupes crees par les tests']';

    INSERT INTO PERSONNE (id_personne, courriel_normalise)
    VALUES (9000000000001, 'test_c1c2_1@example.test');
    INSERT INTO PERSONNE (id_personne, courriel_normalise)
    VALUES (9000000000002, 'test_c1c2_2@example.test');
    INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
    VALUES (9000000000001, 2, 9000000000001, 'TEST_C1C2 client 1');
    INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
    VALUES (9000000000002, 4, 9000000000002, 'TEST_C1C2 client 2');

    INSERT INTO PANIER VALUES (9000000000002, 2, 'TEST_C1C2 Angers', 'mixte',
        TIMESTAMP '2030-06-01 10:00:00', 60, 10, 12.50);
    INSERT INTO PANIER VALUES (9000000000003, 3, 'TEST_C1C2 Laval', 'fruits',
        TIMESTAMP '2030-06-01 10:00:00', 60, 5, 20);
    INSERT INTO PANIER VALUES (9000000000004, 4, 'TEST_C1C2 Le Mans', 'fromage',
        TIMESTAMP '2030-06-01 10:00:00', 60, 3, 8);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Jeu d''essai cree : capacites Angers 10, Laval 5, Le Mans 3.');
END;
/
