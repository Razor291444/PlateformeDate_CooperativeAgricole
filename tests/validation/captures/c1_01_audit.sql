-- C1 : chaque INSERT, UPDATE et DELETE sur COMMANDE laisse une trace
EXEC DBMS_SESSION.SET_IDENTIFIER('demo_c1')
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (9000000000101, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 2, 20, 'CONFIRMEE');
UPDATE COMMANDE SET nb_places = 3, montant = 30 WHERE id_commande = 9000000000101;
UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = 9000000000101;
DELETE FROM COMMANDE WHERE id_commande = 9000000000101;
SELECT operation, id_commande, ancien_statut, nouveau_statut, ancien_nb_places AS avant,
       nouveau_nb_places AS apres, utilisateur_appli AS acteur, TO_CHAR(horodatage, 'HH24:MI:SS.FF3') AS heure
  FROM AUDIT_COMMANDE WHERE id_commande = 9000000000101 ORDER BY id_audit;
ROLLBACK;
