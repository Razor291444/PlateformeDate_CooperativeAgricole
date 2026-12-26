-- C3 : panier du Mans, capacite 3, sans passer par le package
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (9000000000101, 9000000000001, 9000000000004, TIMESTAMP '2030-05-01 09:00:00', 3, 24, 'CONFIRMEE');
SELECT p.id_panier, p.capacite, SUM(c.nb_places) AS confirmees, COUNT(*) AS commandes
  FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
 WHERE p.id_panier = 9000000000004 GROUP BY p.id_panier, p.capacite;
-- Une place de plus : refus du trigger TRG_CMD_CAPACITE
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (9000000000102, 9000000000002, 9000000000004, TIMESTAMP '2030-05-01 09:00:00', 1, 8, 'CONFIRMEE');
SELECT p.id_panier, p.capacite, SUM(c.nb_places) AS confirmees, COUNT(*) AS commandes
  FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
 WHERE p.id_panier = 9000000000004 GROUP BY p.id_panier, p.capacite;
ROLLBACK;
