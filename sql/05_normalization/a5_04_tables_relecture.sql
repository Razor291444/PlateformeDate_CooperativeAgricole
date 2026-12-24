/*
 * a5_04_tables_relecture.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : tables vides qui recoivent les fichiers CSV relus par a5_relire.sh.
 * A5_PLAT = le fichier a plat ; A5_COMPL_* = les complements. Sans contrainte : les
 * tests doivent pouvoir constater un doublon ou un NULL. S'arrete si un nom est pris.
 */
SET FEEDBACK ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
CREATE TABLE A5_PLAT                AS SELECT * FROM V_A5_COMMANDE_PLATE WHERE 1 = 0;
CREATE TABLE A5_COMPL_SITE          AS SELECT * FROM SITE WHERE 1 = 0;
CREATE TABLE A5_COMPL_PERSONNE      AS SELECT id_personne + 0 AS id_personne, courriel_normalise, id_personne_parrain FROM PERSONNE WHERE 1 = 0;
CREATE TABLE A5_COMPL_CLIENT_SOURCE AS SELECT * FROM CLIENT_SOURCE WHERE 1 = 0;
CREATE TABLE A5_COMPL_PANIER        AS SELECT * FROM PANIER WHERE 1 = 0;
CREATE TABLE A5_COMPL_GROUPE        AS SELECT * FROM GROUPE WHERE 1 = 0;
