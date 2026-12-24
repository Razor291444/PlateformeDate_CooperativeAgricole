/*
 * a5_04_tables_relecture.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : tables vides qui recoivent les fichiers CSV relus par a5_relire.sh.
 * A5_PLAT = le fichier a plat ; A5_COMPL_* = les complements. Sans contrainte : les
 * tests doivent pouvoir constater un doublon ou un NULL.
 *   @a5_04_tables_relecture.sql <JETON>
 */
SET FEEDBACK ON
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DEFINE JETON = '&1'
@@a5_inscrire.sql AVANT A5_PLAT TABLE
CREATE TABLE A5_PLAT                AS SELECT * FROM V_A5_COMMANDE_PLATE WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_PLAT TABLE
@@a5_inscrire.sql AVANT A5_COMPL_SITE TABLE
CREATE TABLE A5_COMPL_SITE          AS SELECT * FROM SITE WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_COMPL_SITE TABLE
@@a5_inscrire.sql AVANT A5_COMPL_PERSONNE TABLE
CREATE TABLE A5_COMPL_PERSONNE      AS SELECT id_personne + 0 AS id_personne, courriel_normalise, id_personne_parrain FROM PERSONNE WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_COMPL_PERSONNE TABLE
@@a5_inscrire.sql AVANT A5_COMPL_CLIENT_SOURCE TABLE
CREATE TABLE A5_COMPL_CLIENT_SOURCE AS SELECT * FROM CLIENT_SOURCE WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_COMPL_CLIENT_SOURCE TABLE
@@a5_inscrire.sql AVANT A5_COMPL_PANIER TABLE
CREATE TABLE A5_COMPL_PANIER        AS SELECT * FROM PANIER WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_COMPL_PANIER TABLE
@@a5_inscrire.sql AVANT A5_COMPL_GROUPE TABLE
CREATE TABLE A5_COMPL_GROUPE        AS SELECT * FROM GROUPE WHERE 1 = 0;
@@a5_inscrire.sql APRES A5_COMPL_GROUPE TABLE
