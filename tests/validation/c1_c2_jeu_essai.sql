/*
 * c1_c2_jeu_essai.sql - jeu d'essai de C1 et C2 : identifiants >= 9000000000000,
 * libelles prefixes TEST_C1C2. Les sites 2, 3 et 4 du jeu fourni sont requis.
 */
SET SERVEROUTPUT ON
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM PANIER WHERE id_panier >= 9000000000000;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20973,
            'Jeu d''essai deja present : lancer c1_c2_nettoyage.sql puis recommencer');
    END IF;

    INSERT INTO PERSONNE (id_personne) VALUES (9000000000001);
    INSERT INTO PERSONNE (id_personne) VALUES (9000000000002);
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
