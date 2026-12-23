/*
 * c4_donnees.sql - petit jeu synthetique, charge avant C1-C2-C3 comme les
 * vraies donnees. Panier 101 (Angers) : capacite 5, 4 places confirmees, donc
 * UNE place restante. Panier 102 (Laval) : 5 places libres.
 */
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
INSERT INTO SITE (id_site, nom, ville, role) VALUES (1, 'Essai C4 Angers', 'Angers', 'SIEGE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (2, 'Essai C4 Laval', 'Laval', 'SITE');
INSERT INTO PERSONNE (id_personne, courriel_normalise) VALUES (1, 'c4_a@example.test');
INSERT INTO PERSONNE (id_personne, courriel_normalise) VALUES (2, 'c4_b@example.test');
INSERT INTO PERSONNE (id_personne, courriel_normalise) VALUES (3, 'c4_ancien@example.test');
INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
VALUES (1, 1, 1, 'Client de A');
INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
VALUES (2, 2, 2, 'Client de B');
INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
VALUES (3, 1, 3, 'Client deja inscrit');
INSERT INTO PANIER (id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire)
VALUES (101, 1, 'Essai C4 Angers', 'ESSAI', TIMESTAMP '2030-06-01 10:00:00', 60, 5, 10);
INSERT INTO PANIER (id_panier, id_site, libelle, categorie, debut, duree_minutes, capacite, prix_unitaire)
VALUES (102, 2, 'Essai C4 Laval', 'ESSAI', TIMESTAMP '2030-06-01 10:00:00', 60, 5, 10);
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
VALUES (1, 3, 101, TIMESTAMP '2026-01-01 10:00:00', 4, 40, 'CONFIRMEE');
COMMIT;
PROMPT OK : jeu synthetique C4 charge.
