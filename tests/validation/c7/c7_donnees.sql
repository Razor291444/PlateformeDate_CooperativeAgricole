/*
 * c7_donnees.sql - COOP_C7 : sites, jeu d'essai commun, coordonnees fictives,
 * sites autorises et deux groupes. Commandes : Angers 1, Laval 2, Le Mans 1.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
INSERT INTO SITE (id_site, nom, ville, role) VALUES (1, 'Essai C7 Paris', 'Paris', 'SIEGE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (2, 'Essai C7 Angers', 'Angers', 'SITE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (3, 'Essai C7 Laval', 'Laval', 'SITE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (4, 'Essai C7 Le Mans', 'Le Mans', 'SITE');
COMMIT;
@../c1_c2_jeu_essai.sql
UPDATE CLIENT_SOURCE SET prenom_source = 'Camille', email_source = 'camille@example.test',
       telephone_source = '0200000001' WHERE id_client_source = 9000000000001;
UPDATE CLIENT_SOURCE SET prenom_source = 'Dominique', email_source = 'dominique@example.test',
       telephone_source = '0200000002' WHERE id_client_source = 9000000000002;
-- Un site par agent ; tous les sites pour l'analyste et l'operateur ; aucun pour
-- l'auditeur, qui ne lit que le journal.
INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('C7_AGENT_ANGERS', 2);
INSERT INTO COMPTE_SITE (compte, id_site) VALUES ('C7_AGENT_LAVAL', 3);
INSERT INTO COMPTE_SITE (compte, id_site) SELECT 'C7_ANALYSTE', id_site FROM SITE;
INSERT INTO COMPTE_SITE (compte, id_site) SELECT 'C7_OPERATEUR', id_site FROM SITE;
COMMIT;
-- Test seulement : inscrit tout nouveau groupe au registre du jeu d'essai, dans
-- la transaction qui le cree.
CREATE OR REPLACE TRIGGER C7_INSCRIRE_GROUPE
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
    l.TRIM(2);
    l(1).id_client_source := 9000000000002; l(1).id_panier := 9000000000003; l(1).nb_places := 2;
    PKG_COMMANDE_GROUPEE.passer_commande(l, g);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Places confirmees : Angers 2/10, Laval 3/5, Le Mans 1/3.');
END;
/
EXIT
