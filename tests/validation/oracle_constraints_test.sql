SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE
    v_count NUMBER;
    v_error VARCHAR2(4000);

    PROCEDURE expect_rejection(
        p_label IN VARCHAR2,
        p_sql IN VARCHAR2,
        p_expected IN VARCHAR2
    ) IS
        v_error VARCHAR2(4000);
    BEGIN
        BEGIN
            EXECUTE IMMEDIATE p_sql;
        EXCEPTION
            WHEN OTHERS THEN
                v_error := SQLERRM;
        END;

        IF v_error IS NULL THEN
            RAISE_APPLICATION_ERROR(
                -20980,
                'REFUSE ATTENDU mais insertion acceptee: ' || p_label
            );
        END IF;

        IF INSTR(v_error, p_expected) = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20981,
                'Erreur inattendue pour ' || p_label || ': ' || v_error
            );
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            'REFUSE: ' || p_label || ' [' || p_expected || ']'
        );
    END;
BEGIN
    INSERT INTO SITE (id_site, nom, ville, role)
    VALUES (1, 'Site test', 'Angers', 'SITE');

    INSERT INTO SITE (id_site, nom, ville, role)
    VALUES (2, 'Siege test', 'Paris', 'SIEGE');

    INSERT INTO PERSONNE (id_personne, courriel_normalise)
    VALUES (10, 'client@example.test');

    INSERT INTO PERSONNE (id_personne)
    VALUES (11);

    INSERT INTO PERSONNE (id_personne)
    VALUES (12);

    INSERT INTO PERSONNE (id_personne)
    VALUES (15);

    DBMS_OUTPUT.PUT_LINE(
        'ACCEPTE: plusieurs personnes peuvent avoir un courriel absent.'
    );

    INSERT INTO CLIENT_SOURCE (
        id_client_source, id_site_origine, id_personne, nom_source
    ) VALUES (100, 1, 10, 'Client valide');

    INSERT INTO CLIENT_SOURCE (
        id_client_source, id_site_origine, id_personne, nom_source
    ) VALUES (101, 2, 11, 'Client sans email');

    INSERT INTO PANIER (
        id_panier, id_site, libelle, categorie, debut,
        duree_minutes, capacite, prix_unitaire
    ) VALUES (
        200, 1, 'Panier test', 'Legumes',
        TIMESTAMP '2030-01-01 10:00:00', 60, 3, 10.00
    );

    INSERT INTO PANIER (
        id_panier, id_site, libelle, categorie, debut,
        duree_minutes, capacite, prix_unitaire
    ) VALUES (
        201, 2, 'Panier groupe', 'Fruits',
        TIMESTAMP '2030-01-01 10:00:00', 60, 1, 5.00
    );

    INSERT INTO GROUPE (id_groupe)
    VALUES (300);

    INSERT INTO COMMANDE (
        id_commande, id_client_source, id_panier, date_commande,
        nb_places, montant, statut
    ) VALUES (
        400, 100, 200, TIMESTAMP '2030-01-01 09:00:00',
        2, 0, 'CONFIRMEE'
    );

    DBMS_OUTPUT.PUT_LINE(
        'ACCEPTE: commande valide, montant nul et quantite entiere.'
    );

    expect_rejection(
        'R07 montant negatif',
        'INSERT INTO COMMANDE VALUES (401, 100, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 09:00:00'', 1, -1, ''CONFIRMEE'')',
        'CK_CMD_AMOUNT_NONNEG'
    );

    expect_rejection(
        'R09 quantite fractionnaire',
        'INSERT INTO COMMANDE VALUES (402, 100, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 09:00:00'', 1.5, 1, ''CONFIRMEE'')',
        'CK_CMD_QTY_POS'
    );

    expect_rejection(
        'R10 statut hors domaine',
        'INSERT INTO COMMANDE VALUES (403, 100, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 09:00:00'', 1, 1, ''EN_ATTENTE'')',
        'CK_CMD_STATUS'
    );

    expect_rejection(
        'R06 client inexistant',
        'INSERT INTO COMMANDE VALUES (404, 999, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 09:00:00'', 1, 1, ''CONFIRMEE'')',
        'FK_CMD_CLIENT'
    );

    expect_rejection(
        'R08 date apres debut',
        'INSERT INTO COMMANDE VALUES (405, 100, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 11:00:00'', 1, 1, ''CONFIRMEE'')',
        'ORA-20001'
    );

    expect_rejection(
        'R12 depassement de capacite',
        'INSERT INTO COMMANDE VALUES (406, 100, 200, NULL, '
            || 'TIMESTAMP ''2030-01-01 09:00:00'', 2, 1, ''CONFIRMEE'')',
        'ORA-20003'
    );

    expect_rejection(
        'R08 modification du debut invalide',
        'UPDATE PANIER SET debut = TIMESTAMP '
            || '''2030-01-01 08:00:00'' WHERE id_panier = 200',
        'ORA-20004'
    );

    expect_rejection(
        'R12 capacite reduite sous les reservations',
        'UPDATE PANIER SET capacite = 1 WHERE id_panier = 200',
        'ORA-20005'
    );

    expect_rejection(
        'courriel normalise duplique',
        'INSERT INTO PERSONNE (id_personne, courriel_normalise) '
            || 'VALUES (13, ''client@example.test'')',
        'UQ_PERS_EMAIL_NORM'
    );

    expect_rejection(
        'courriel non normalise',
        'INSERT INTO PERSONNE (id_personne, courriel_normalise) '
            || 'VALUES (14, '' Client@example.test '')',
        'CK_PERS_EMAIL_NORM'
    );

    expect_rejection(
        'R01 role hors domaine',
        'INSERT INTO SITE (id_site, nom, ville, role) '
            || 'VALUES (3, ''Autre'', ''Laval'', ''DEPOT'')',
        'CK_SITE_ROLE'
    );

    expect_rejection(
        'PK site dupliquee',
        'INSERT INTO SITE (id_site, nom, ville, role) '
            || 'VALUES (1, ''Doublon'', ''Laval'', ''SITE'')',
        'PK_SITE'
    );

    expect_rejection(
        'R02 site source inexistant',
        'INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, '
            || 'id_personne) VALUES (102, 999, 10)',
        'FK_CS_SITE'
    );

    expect_rejection(
        'R05 capacite nulle',
        'INSERT INTO PANIER (id_panier, id_site, libelle, categorie, debut, '
            || 'duree_minutes, capacite, prix_unitaire) VALUES (202, 1, '
            || '''Capacite invalide'', ''Test'', TIMESTAMP '
            || '''2030-01-01 10:00:00'', 60, 0, 1)',
        'CK_PANIER_CAPACITE_POS'
    );

    expect_rejection(
        'R05 capacite fractionnaire',
        'INSERT INTO PANIER (id_panier, id_site, libelle, categorie, debut, '
            || 'duree_minutes, capacite, prix_unitaire) VALUES (203, 1, '
            || '''Capacite invalide'', ''Test'', TIMESTAMP '
            || '''2030-01-01 10:00:00'', 60, 1.5, 1)',
        'CK_PANIER_CAPACITE_POS'
    );

    expect_rejection(
        'auto-parrainage',
        'UPDATE PERSONNE SET id_personne_parrain = 15 '
            || 'WHERE id_personne = 15',
        'CK_PERS_PARRAIN_DIFF'
    );

    SAVEPOINT avant_groupe;
    BEGIN
        INSERT INTO COMMANDE (
            id_commande, id_client_source, id_panier, id_groupe,
            date_commande, nb_places, montant, statut
        ) VALUES (
            407, 100, 200, 300,
            TIMESTAMP '2030-01-01 09:00:00', 1, 10, 'CONFIRMEE'
        );

        INSERT INTO COMMANDE (
            id_commande, id_client_source, id_panier, id_groupe,
            date_commande, nb_places, montant, statut
        ) VALUES (
            408, 101, 201, 300,
            TIMESTAMP '2030-01-01 09:00:00', 2, 10, 'CONFIRMEE'
        );

        RAISE_APPLICATION_ERROR(
            -20982,
            'Le groupe depassant une capacite aurait du etre refuse'
        );
    EXCEPTION
        WHEN OTHERS THEN
            v_error := SQLERRM;
            IF INSTR(v_error, 'ORA-20003') = 0 THEN
                RAISE;
            END IF;

            ROLLBACK TO avant_groupe;
            DBMS_OUTPUT.PUT_LINE(
                'REFUSE: groupe multi-sites, rollback complet requis [ORA-20003]'
            );
    END;

    SELECT COUNT(*)
      INTO v_count
      FROM COMMANDE
     WHERE id_commande IN (407, 408);

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20983,
            'Le rollback du groupe a laisse une commande partielle'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'ACCEPTE: aucune commande partielle ne subsiste apres rollback du groupe.'
    );
END;
/

ROLLBACK;
PROMPT Tests termines ; toutes les donnees de test ont ete annulees.
