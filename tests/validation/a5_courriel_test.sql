/*
 * a5_courriel_test.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : ou disparait l'espace initial de certains courriels ? Lecture seule.
 * STG_CLIENTS est remplie par SQL*Loader (loader/clients.ctl, Yasmine) a partir du CSV
 * brut ; CLIENT_SOURCE est remplie a partir de STG_CLIENTS (03_load_target.sql).
 * Le CSV brut est compare par a5_courriel_brut.py.
 */
SET LINESIZE 160 PAGESIZE 50 TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
COLUMN etape FORMAT A34
COLUMN octets FORMAT A60
PROMPT
PROMPT === A5, espaces autour des courriels, etape par etape ===
SELECT 'STG_CLIENTS, apres SQL*Loader' AS etape, COUNT(CASE WHEN email LIKE ' %' THEN 1 END) AS espace_initial,
       COUNT(CASE WHEN email LIKE '% ' THEN 1 END) AS espace_final FROM STG_CLIENTS
UNION ALL
SELECT 'CLIENT_SOURCE.email_source', COUNT(CASE WHEN email_source LIKE ' %' THEN 1 END),
       COUNT(CASE WHEN email_source LIKE '% ' THEN 1 END) FROM CLIENT_SOURCE;
SELECT COUNT(*) AS clients_dont_le_courriel_change_entre_ces_deux_tables
  FROM STG_CLIENTS s JOIN CLIENT_SOURCE c ON c.id_client_source = s.id_client
 WHERE DECODE(s.email, c.email_source, 0, 1) = 1;
PROMPT
PROMPT Exemple, client 20473 : caracteres reellement enregistres
SELECT DUMP(email_source, 1017) AS octets FROM CLIENT_SOURCE WHERE id_client_source = 20473;
