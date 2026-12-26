-- c5_sites.sql - sites requis par le jeu d'essai commun (c1_c2_jeu_essai.sql).
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
INSERT INTO SITE (id_site, nom, ville, role) VALUES (2, 'Essai C5 Angers', 'Angers', 'SIEGE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (3, 'Essai C5 Laval', 'Laval', 'SITE');
INSERT INTO SITE (id_site, nom, ville, role) VALUES (4, 'Essai C5 Le Mans', 'Le Mans', 'SITE');
COMMIT;
