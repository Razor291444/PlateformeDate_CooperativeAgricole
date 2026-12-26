/*
 * c1_c2_nettoyage.sql - retire uniquement le jeu d'essai C1-C2.
 *
 * Ciblage, sans aucune plage d'identifiants (voir c1_c2_jeu_essai.sql) :
 *   paniers, clients, personnes : identifiant exact ET marqueur ;
 *   commandes et leurs traces   : client d'essai ET panier d'essai ;
 *   groupes                     : inscrits par les tests dans ESSAI_C1C2_GROUPE.
 * Un groupe non inscrit est toujours conserve, meme s'il devient vide. Un groupe
 * inscrit est conserve s'il contient encore une commande etrangere.
 * Si une donnee etrangere depend encore du jeu d'essai, la cle etrangere bloque
 * la suppression et tout le nettoyage est annule.
 * La suppression de traces est reservee a ce jeu, jamais au journal reel.
 */
SET SERVEROUTPUT ON
DECLARE
    TYPE t_ids IS TABLE OF NUMBER;
    v_paniers   t_ids;
    v_clients   t_ids;
    v_groupes   t_ids := t_ids();
    v_registre  NUMBER;
    v_commandes NUMBER := 0;
    v_nb_grp    NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_registre
      FROM USER_TAB_COMMENTS
     WHERE table_name = 'ESSAI_C1C2_GROUPE'
       AND comments = 'Jeu d''essai C1-C2 : groupes crees par les tests';

    SAVEPOINT avant_nettoyage;
    BEGIN
        -- SQL dynamique : la table n'existe pas en dehors des tests.
        IF v_registre = 1 THEN
            EXECUTE IMMEDIATE 'SELECT id_groupe FROM ESSAI_C1C2_GROUPE'
                BULK COLLECT INTO v_groupes;
        END IF;

        SELECT id_panier BULK COLLECT INTO v_paniers
          FROM PANIER
         WHERE (id_panier = 9000000000002 AND libelle = 'TEST_C1C2 Angers')
            OR (id_panier = 9000000000003 AND libelle = 'TEST_C1C2 Laval')
            OR (id_panier = 9000000000004 AND libelle = 'TEST_C1C2 Le Mans');
        SELECT id_client_source BULK COLLECT INTO v_clients
          FROM CLIENT_SOURCE
         WHERE (id_client_source = 9000000000001 AND nom_source = 'TEST_C1C2 client 1')
            OR (id_client_source = 9000000000002 AND nom_source = 'TEST_C1C2 client 2');

        FOR p IN 1 .. v_paniers.COUNT LOOP
            FOR c IN 1 .. v_clients.COUNT LOOP
                DELETE FROM COMMANDE
                 WHERE id_panier = v_paniers(p) AND id_client_source = v_clients(c);
                v_commandes := v_commandes + SQL%ROWCOUNT;

                DELETE FROM AUDIT_COMMANDE
                 WHERE (ancien_id_panier = v_paniers(p) AND ancien_id_client = v_clients(c))
                    OR (nouvel_id_panier = v_paniers(p) AND nouvel_id_client = v_clients(c));
            END LOOP;
        END LOOP;

        FOR i IN 1 .. v_groupes.COUNT LOOP
            DELETE FROM GROUPE g
             WHERE g.id_groupe = v_groupes(i)
               AND NOT EXISTS (SELECT 1 FROM COMMANDE x WHERE x.id_groupe = g.id_groupe);
            v_nb_grp := v_nb_grp + SQL%ROWCOUNT;
        END LOOP;

        FORALL p IN 1 .. v_paniers.COUNT
            DELETE FROM PANIER WHERE id_panier = v_paniers(p);
        FORALL c IN 1 .. v_clients.COUNT
            DELETE FROM CLIENT_SOURCE WHERE id_client_source = v_clients(c);
        DELETE FROM PERSONNE
         WHERE (id_personne = 9000000000001 AND courriel_normalise = 'test_c1c2_1@example.test')
            OR (id_personne = 9000000000002 AND courriel_normalise = 'test_c1c2_2@example.test');
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO SAVEPOINT avant_nettoyage;
            RAISE;
    END;
    COMMIT;

    -- Le registre n'est retire qu'apres un nettoyage reussi.
    IF v_registre = 1 THEN
        EXECUTE IMMEDIATE 'DROP TABLE ESSAI_C1C2_GROUPE PURGE';
    END IF;
    DBMS_OUTPUT.PUT_LINE('Nettoyage du jeu d''essai C1-C2 : ' || v_paniers.COUNT
        || ' panier(s), ' || v_clients.COUNT || ' client(s), '
        || v_commandes || ' commande(s), ' || v_nb_grp || '/' || v_groupes.COUNT
        || ' groupe(s) inscrit(s) retires.');
END;
/
