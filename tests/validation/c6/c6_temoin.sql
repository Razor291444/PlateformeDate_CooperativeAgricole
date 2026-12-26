/*
 * c6_temoin.sql - connecte en COOP_C6, le proprietaire : les objets et les
 * instructions refuses aux autres comptes existent et fonctionnent. Un refus
 * constate ailleurs ne vient donc pas d'une faute de frappe. Tout est annule.
 */
@@c6_connexion.sql
DECLARE
@@c6_assertions.sql
    PROCEDURE marche(p_instruction VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_instruction;
        noter(TRUE, 'temoin ' || SUBSTR(REPLACE(p_instruction, CHR(10), ' '), 1, 90) || ' : execute');
    EXCEPTION
        WHEN OTHERS THEN noter(FALSE, 'temoin ' || SUBSTR(p_instruction, 1, 60) || ' : ' || SUBSTR(SQLERRM, 1, 100));
    END;
BEGIN
    FOR t IN (SELECT 'SITE' AS nom FROM DUAL UNION ALL SELECT 'PERSONNE' FROM DUAL
              UNION ALL SELECT 'CLIENT_SOURCE' FROM DUAL UNION ALL SELECT 'PANIER' FROM DUAL
              UNION ALL SELECT 'GROUPE' FROM DUAL UNION ALL SELECT 'COMMANDE' FROM DUAL
              UNION ALL SELECT 'AUDIT_COMMANDE' FROM DUAL UNION ALL SELECT 'COMPTE_SITE' FROM DUAL) LOOP
        marche('SELECT COUNT(*) FROM COOP_C6.' || t.nom);
    END LOOP;
    marche('INSERT INTO COOP_C6.COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places,'
        || ' montant, statut) VALUES (9000000000101, 9000000000001, 9000000000002, SYSTIMESTAMP, 1, 1, ''CONFIRMEE'')');
    marche('UPDATE COOP_C6.COMMANDE SET nb_places = nb_places + 1 WHERE id_commande = 9000000000101');
    marche('DELETE FROM COOP_C6.COMMANDE WHERE id_commande = 9000000000101');
    marche('UPDATE COOP_C6.PANIER SET capacite = capacite + 100');
    marche('SELECT COOP_C6.SEQ_COMMANDE.NEXTVAL FROM DUAL');
    marche('UPDATE COOP_C6.AUDIT_COMMANDE SET utilisateur_bd = ''AUTRE''');
    marche(appel_package(1, 1, 1));
    ROLLBACK;
    -- WITH READ ONLY : meme le proprietaire ne peut pas ecrire par les vues.
    FOR v IN (SELECT view_name FROM USER_VIEWS WHERE view_name LIKE 'V\_%' ESCAPE '\' ORDER BY 1) LOOP
        -- ORA-42399 : vue en lecture seule. Les vues agregees sont refusees plus tot.
        refus('E', 'DELETE FROM COOP_C6.' || v.view_name,
              CASE WHEN v.view_name = 'V_STAT_VENTES' THEN -1732
                   WHEN v.view_name IN ('V_PANIER_DISPO', 'V_PANIER_SITE') AND NOT c_recent THEN -1752
                   ELSE -42399 END);
    END LOOP;
    lit('D', 'compte absent de COMPTE_SITE : lignes visibles', 'SELECT COUNT(*) FROM COOP_C6.V_COMMANDE_SITE', '0');
    bilan;
END;
/
