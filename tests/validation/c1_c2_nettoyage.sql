/*
 * c1_c2_nettoyage.sql - retire uniquement le jeu d'essai C1-C2, y compris ses
 * traces d'audit (suppression reservee aux tests, jamais au journal reel).
 */
SET SERVEROUTPUT ON
DECLARE
    TYPE t_ids IS TABLE OF NUMBER;
    v_groupes t_ids;
BEGIN
    SELECT DISTINCT id_groupe BULK COLLECT INTO v_groupes
      FROM COMMANDE
     WHERE id_panier >= 9000000000000 AND id_groupe IS NOT NULL;

    DELETE FROM COMMANDE WHERE id_panier >= 9000000000000;
    FORALL i IN 1 .. v_groupes.COUNT
        DELETE FROM GROUPE g
         WHERE g.id_groupe = v_groupes(i)
           AND NOT EXISTS (SELECT 1 FROM COMMANDE c WHERE c.id_groupe = g.id_groupe);
    DELETE FROM AUDIT_COMMANDE
     WHERE ancien_id_panier >= 9000000000000 OR nouvel_id_panier >= 9000000000000;
    DELETE FROM PANIER        WHERE id_panier        >= 9000000000000;
    DELETE FROM CLIENT_SOURCE WHERE id_client_source >= 9000000000000;
    DELETE FROM PERSONNE      WHERE id_personne      >= 9000000000000;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Jeu d''essai C1-C2 supprime.');
END;
/
