-- c6_inscrire.sql <nom> - ADMINISTRATEUR : inscrit un compte ou un role qui vient
-- d'etre cree par la demonstration.
SET VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
INSERT INTO COOP_C6.ESSAI_C6_REGISTRE SELECT name, user# FROM SYS.USER$ WHERE name = '&1';
COMMIT;
