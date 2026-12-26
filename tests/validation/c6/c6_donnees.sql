/*
 * c6_donnees.sql - COOP_C6 : sites, jeu d'essai commun, coordonnees fictives,
 * sites des deux agents et un groupe de reference sur trois sites.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
INSERT INTO SITE (id_site, nom, ville, role) VALUES (1, 'Essai C6 Paris', 'Paris', 'SIEGE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (2, 'Essai C6 Angers', 'Angers', 'SITE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (3, 'Essai C6 Laval', 'Laval', 'SITE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (4, 'Essai C6 Le Mans', 'Le Mans', 'SITE');
COMMIT;
@../c1_c2_jeu_essai.sql

UPDATE CLIENT_SOURCE SET prenom_source = 'Camille', email_source = 'camille@example.test',
       telephone_source = '0200000001' WHERE id_client_source = 9000000000001;
UPDATE CLIENT_SOURCE SET prenom_source = 'Dominique', email_source = 'dominique@example.test',
       telephone_source = '0200000002' WHERE id_client_source = 9000000000002;
INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('C6_AGENT_ANGERS', 2);
INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('C6_AGENT_LAVAL', 3);
COMMIT;

-- Test seulement : inscrit tout nouveau groupe au registre du jeu d'essai, dans
-- la transaction qui le cree. L'operateur n'a ainsi aucun droit sur ce registre.
CREATE OR REPLACE TRIGGER C6_INSCRIRE_GROUPE
AFTER INSERT ON GROUPE FOR EACH ROW
BEGIN
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (:NEW.id_groupe);
END;
/
DECLARE
    l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    g NUMBER;
BEGIN
    l.EXTEND(3);
    l(1).id_client_source := 9000000000001; l(1).id_panier := 9000000000002; l(1).nb_places := 2;
    l(2).id_client_source := 9000000000001; l(2).id_panier := 9000000000003; l(2).nb_places := 1;
    l(3).id_client_source := 9000000000002; l(3).id_panier := 9000000000004; l(3).nb_places := 1;
    PKG_COMMANDE_GROUPEE.passer_commande(l, g);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Groupe de reference : Angers 2 places, Laval 1, Le Mans 1.');
END;
/
