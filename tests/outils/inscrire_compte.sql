-- inscrire_compte.sql <suffixe> <nom> - ADMINISTRATEUR : inscrit au registre un
-- compte ou un role que la demonstration vient de creer.
SET VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
INSERT INTO COOP_&1..ESSAI_REGISTRE SELECT name, user# FROM SYS.USER$ WHERE name = '&2';
COMMIT;
EXIT
