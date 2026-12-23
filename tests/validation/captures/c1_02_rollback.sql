-- C1 : ROLLBACK annule la commande ET ses traces
SELECT 'avant' AS moment, (SELECT COUNT(*) FROM COMMANDE WHERE id_commande = 9000000000101) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE id_commande = 9000000000101) AS traces FROM DUAL;
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (9000000000101, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 2, 20, 'CONFIRMEE');
UPDATE COMMANDE SET nb_places = 3 WHERE id_commande = 9000000000101;
SELECT 'dans la transaction' AS moment, (SELECT COUNT(*) FROM COMMANDE WHERE id_commande = 9000000000101) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE id_commande = 9000000000101) AS traces FROM DUAL;
ROLLBACK;
SELECT 'apres ROLLBACK' AS moment, (SELECT COUNT(*) FROM COMMANDE WHERE id_commande = 9000000000101) AS commandes,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE id_commande = 9000000000101) AS traces FROM DUAL;
