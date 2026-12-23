/*
 * 04_c2_pkg_commande_groupee_body.sql - C2 : corps du package.
 *
 * Le package controle le groupe entier avant d'ecrire (messages precis, cumul
 * par panier). TRG_CMD_R08 et TRG_CMD_CAPACITE (Ruben) appliquent les memes
 * regles a chaque insertion et restent le dernier rempart, y compris pour les
 * ecritures qui ne passent pas par le package.
 */
PROMPT === C2 : corps du package ===

CREATE OR REPLACE PACKAGE BODY PKG_COMMANDE_GROUPEE AS

    c_id_max      CONSTANT NUMBER := 9999999999999999999; -- NUMBER(19,0)
    c_montant_max CONSTANT NUMBER := 9999999999.99;       -- NUMBER(12,2)

    TYPE t_panier IS RECORD (
        id_panier        PANIER.id_panier%TYPE,
        id_site          PANIER.id_site%TYPE,
        debut            PANIER.debut%TYPE,
        capacite         PANIER.capacite%TYPE,
        prix_unitaire    PANIER.prix_unitaire%TYPE,
        places_demandees NUMBER
    );
    -- Cle = identifiant complete a 19 chiffres : l'ordre de parcours est l'ordre
    -- numerique, quels que soient les parametres NLS de la session.
    TYPE t_paniers IS TABLE OF t_panier INDEX BY VARCHAR2(19);

    FUNCTION txt(p_nombre IN NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN NVL(TO_CHAR(p_nombre, 'TM9'), 'NULL');
    END txt;

    FUNCTION cle(p_id_panier IN NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN LPAD(TO_CHAR(p_id_panier, 'TM9'), 19, '0');
    END cle;

    FUNCTION id_valide(p_id IN NUMBER) RETURN BOOLEAN IS
    BEGIN
        RETURN p_id IS NOT NULL
           AND p_id BETWEEN 0 AND c_id_max
           AND p_id = TRUNC(p_id);
    END id_valide;

    -- Controles sans verrou, puis cumul des places demandees par panier.
    PROCEDURE controler_lignes(
        p_lignes  IN  t_lignes,
        p_paniers OUT t_paniers
    ) IS
        v_i   PLS_INTEGER;
        v_nb  NUMBER;
        v_cle VARCHAR2(19);
    BEGIN
        IF p_lignes IS NULL OR p_lignes.COUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20100, 'Commande groupee refusee : aucune ligne demandee');
        END IF;

        v_i := p_lignes.FIRST;
        WHILE v_i IS NOT NULL LOOP
            IF NOT id_valide(p_lignes(v_i).id_client_source)
               OR NOT id_valide(p_lignes(v_i).id_panier) THEN
                RAISE_APPLICATION_ERROR(-20101, 'Ligne ' || v_i
                    || ' : identifiant client ou panier absent ou invalide');
            END IF;

            IF p_lignes(v_i).nb_places IS NULL
               OR p_lignes(v_i).nb_places < 1
               OR p_lignes(v_i).nb_places <> TRUNC(p_lignes(v_i).nb_places) THEN
                RAISE_APPLICATION_ERROR(-20102, 'Ligne ' || v_i
                    || ' : R09 quantite invalide (' || txt(p_lignes(v_i).nb_places)
                    || '), entier >= 1 attendu');
            END IF;

            IF p_lignes(v_i).montant < 0
               OR p_lignes(v_i).montant > c_montant_max
               OR p_lignes(v_i).montant <> ROUND(p_lignes(v_i).montant, 2) THEN
                RAISE_APPLICATION_ERROR(-20103, 'Ligne ' || v_i
                    || ' : R07 montant invalide (' || txt(p_lignes(v_i).montant)
                    || '), valeur >= 0 a deux decimales au plus attendue');
            END IF;

            SELECT COUNT(*) INTO v_nb
              FROM CLIENT_SOURCE
             WHERE id_client_source = p_lignes(v_i).id_client_source;
            IF v_nb = 0 THEN
                RAISE_APPLICATION_ERROR(-20104, 'Ligne ' || v_i
                    || ' : R06 client source inexistant ('
                    || txt(p_lignes(v_i).id_client_source) || ')');
            END IF;

            v_cle := cle(p_lignes(v_i).id_panier);
            IF NOT p_paniers.EXISTS(v_cle) THEN
                p_paniers(v_cle).id_panier := p_lignes(v_i).id_panier;
                p_paniers(v_cle).places_demandees := 0;
            END IF;
            p_paniers(v_cle).places_demandees :=
                p_paniers(v_cle).places_demandees + p_lignes(v_i).nb_places;

            v_i := p_lignes.NEXT(v_i);
        END LOOP;
    END controler_lignes;

    -- Verrouille les paniers par identifiant croissant (ordre commun a tous les
    -- appels, prescrit par R12), puis lit les places confirmees sous verrou.
    PROCEDURE reserver_paniers(p_paniers IN OUT NOCOPY t_paniers) IS
        v_cle        VARCHAR2(19);
        v_confirmees NUMBER;
        -- Delai FOR UPDATE WAIT depasse : ORA-30006 ou ORA-00054 selon la version.
        e_delai      EXCEPTION;
        e_occupe     EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_delai,  -30006);
        PRAGMA EXCEPTION_INIT(e_occupe, -54);
    BEGIN
        v_cle := p_paniers.FIRST;
        WHILE v_cle IS NOT NULL LOOP
            BEGIN
                SELECT id_site, debut, capacite, prix_unitaire
                  INTO p_paniers(v_cle).id_site,
                       p_paniers(v_cle).debut,
                       p_paniers(v_cle).capacite,
                       p_paniers(v_cle).prix_unitaire
                  FROM PANIER
                 WHERE id_panier = p_paniers(v_cle).id_panier
                   FOR UPDATE WAIT 10;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    RAISE_APPLICATION_ERROR(-20105, 'R06 panier inexistant ('
                        || txt(p_paniers(v_cle).id_panier) || ')');
                WHEN e_delai OR e_occupe THEN
                    RAISE_APPLICATION_ERROR(-20108, 'Panier '
                        || txt(p_paniers(v_cle).id_panier)
                        || ' en cours de reservation par une autre transaction ; reessayer');
            END;
            v_cle := p_paniers.NEXT(v_cle);
        END LOOP;

        v_cle := p_paniers.FIRST;
        WHILE v_cle IS NOT NULL LOOP
            SELECT NVL(SUM(nb_places), 0) INTO v_confirmees
              FROM COMMANDE
             WHERE id_panier = p_paniers(v_cle).id_panier
               AND statut = 'CONFIRMEE';

            IF v_confirmees + p_paniers(v_cle).places_demandees
               > p_paniers(v_cle).capacite THEN
                RAISE_APPLICATION_ERROR(-20107, 'R12 capacite depassee : panier '
                    || txt(p_paniers(v_cle).id_panier)
                    || ' (site ' || txt(p_paniers(v_cle).id_site)
                    || '), capacite ' || txt(p_paniers(v_cle).capacite)
                    || ', deja confirmees ' || txt(v_confirmees)
                    || ', demandees par le groupe '
                    || txt(p_paniers(v_cle).places_demandees));
            END IF;
            v_cle := p_paniers.NEXT(v_cle);
        END LOOP;
    END reserver_paniers;

    PROCEDURE passer_commande(
        p_lignes    IN  t_lignes,
        p_id_groupe OUT GROUPE.id_groupe%TYPE
    ) IS
        v_paniers    t_paniers;
        v_id_groupe  GROUPE.id_groupe%TYPE;
        v_maintenant TIMESTAMP := LOCALTIMESTAMP;
        v_date       TIMESTAMP;
        v_i          PLS_INTEGER;
        v_cle        VARCHAR2(19);
    BEGIN
        SAVEPOINT SP_PKG_COMMANDE_GROUPEE;
        BEGIN
            controler_lignes(p_lignes, v_paniers);
            reserver_paniers(v_paniers);

            -- Dates de toutes les lignes avant la premiere ecriture.
            v_i := p_lignes.FIRST;
            WHILE v_i IS NOT NULL LOOP
                v_cle := cle(p_lignes(v_i).id_panier);
                v_date := NVL(p_lignes(v_i).date_commande, v_maintenant);
                IF v_date > v_paniers(v_cle).debut THEN
                    RAISE_APPLICATION_ERROR(-20106, 'Ligne ' || v_i
                        || ' : R08 date de commande '
                        || TO_CHAR(v_date, 'YYYY-MM-DD HH24:MI:SS')
                        || ' posterieure au debut du panier '
                        || TO_CHAR(v_paniers(v_cle).debut, 'YYYY-MM-DD HH24:MI:SS'));
                END IF;
                v_i := p_lignes.NEXT(v_i);
            END LOOP;

            INSERT INTO GROUPE (id_groupe)
            VALUES (SEQ_GROUPE.NEXTVAL)
            RETURNING id_groupe INTO v_id_groupe;

            v_i := p_lignes.FIRST;
            WHILE v_i IS NOT NULL LOOP
                v_cle := cle(p_lignes(v_i).id_panier);
                INSERT INTO COMMANDE (
                    id_commande, id_client_source, id_panier, id_groupe,
                    date_commande, nb_places, montant, statut
                ) VALUES (
                    SEQ_COMMANDE.NEXTVAL,
                    p_lignes(v_i).id_client_source,
                    p_lignes(v_i).id_panier,
                    v_id_groupe,
                    NVL(p_lignes(v_i).date_commande, v_maintenant),
                    p_lignes(v_i).nb_places,
                    NVL(p_lignes(v_i).montant,
                        p_lignes(v_i).nb_places * v_paniers(v_cle).prix_unitaire),
                    'CONFIRMEE'
                );
                v_i := p_lignes.NEXT(v_i);
            END LOOP;
        EXCEPTION
            WHEN OTHERS THEN
                -- Annule groupe, commandes, audit et verrous de cet appel seulement.
                ROLLBACK TO SAVEPOINT SP_PKG_COMMANDE_GROUPEE;
                RAISE;
        END;
        p_id_groupe := v_id_groupe;
    END passer_commande;

END PKG_COMMANDE_GROUPEE;
/
SHOW ERRORS PACKAGE BODY PKG_COMMANDE_GROUPEE
