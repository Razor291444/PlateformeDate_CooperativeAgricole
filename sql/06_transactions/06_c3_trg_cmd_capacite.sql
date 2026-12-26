/*
 * 06_c3_trg_cmd_capacite.sql  (Ahmed Moubarak LAHLYAL - membre C)
 * C3 : REMPLACE le trigger TRG_CMD_CAPACITE defini par Ruben dans
 * sql/01_schema/01_schema_oracle.sql. Le fichier de Ruben n'est pas modifie.
 *
 * Pourquoi : le trigger initial refuse toute operation qui laisse le panier
 * au-dessus de sa capacite, y compris une annulation ou une diminution. Les
 * paniers historiquement sur-reserves ne pouvaient donc pas etre ameliores.
 *
 * Regle : pour chaque panier touche par l'instruction,
 *     variation = places confirmees apres - places confirmees avant ;
 *     refus (-20003) si variation > 0 ET total confirme > capacite.
 *
 * Inchange : nom, evenements, code et message d'erreur, verrou du panier.
 * Le nom etant conserve, une seule regle de capacite s'applique.
 */
CREATE OR REPLACE TRIGGER TRG_CMD_CAPACITE
FOR INSERT OR UPDATE OF id_panier, nb_places, statut ON COMMANDE
COMPOUND TRIGGER
    -- Regle C3 : seule une hausse des places confirmees est controlee.
    TYPE t_variations IS TABLE OF NUMBER INDEX BY VARCHAR2(40);
    g_variations t_variations;

    PROCEDURE ajouter(p_id_panier NUMBER, p_places NUMBER) IS
        v_cle VARCHAR2(40) := TO_CHAR(p_id_panier, 'TM9');
    BEGIN
        IF g_variations.EXISTS(v_cle) THEN
            g_variations(v_cle) := g_variations(v_cle) + p_places;
        ELSE
            g_variations(v_cle) := p_places;
        END IF;
    END ajouter;

    -- Meme verrou que le trigger initial, pris avant la modification : deux
    -- reservations du meme panier passent l'une apres l'autre.
    BEFORE EACH ROW IS
        v_capacite PANIER.capacite%TYPE;
    BEGIN
        SELECT capacite
          INTO v_capacite
          FROM PANIER
         WHERE id_panier = :NEW.id_panier
           FOR UPDATE;
    END BEFORE EACH ROW;

    -- Places liberees sur l'ancien panier, places prises sur le nouveau.
    AFTER EACH ROW IS
    BEGIN
        IF UPDATING AND :OLD.statut = 'CONFIRMEE' THEN
            ajouter(:OLD.id_panier, -:OLD.nb_places);
        END IF;
        IF :NEW.statut = 'CONFIRMEE' THEN
            ajouter(:NEW.id_panier, :NEW.nb_places);
        END IF;
    END AFTER EACH ROW;

    -- COMMANDE n'est relue qu'ici : pas d'erreur de table mutante.
    AFTER STATEMENT IS
        v_cle VARCHAR2(40) := g_variations.FIRST;
        v_id_panier PANIER.id_panier%TYPE;
        v_capacite PANIER.capacite%TYPE;
        v_places_confirmees NUMBER;
    BEGIN
        WHILE v_cle IS NOT NULL LOOP
            IF g_variations(v_cle) > 0 THEN
                v_id_panier := TO_NUMBER(v_cle);

                SELECT capacite
                  INTO v_capacite
                  FROM PANIER
                 WHERE id_panier = v_id_panier;

                SELECT NVL(SUM(nb_places), 0)
                  INTO v_places_confirmees
                  FROM COMMANDE
                 WHERE id_panier = v_id_panier
                   AND statut = 'CONFIRMEE';

                IF v_places_confirmees > v_capacite THEN
                    RAISE_APPLICATION_ERROR(
                        -20003,
                        'R12: capacite du panier depassee'
                    );
                END IF;
            END IF;
            v_cle := g_variations.NEXT(v_cle);
        END LOOP;
    END AFTER STATEMENT;
END TRG_CMD_CAPACITE;
/
SHOW ERRORS TRIGGER TRG_CMD_CAPACITE
