-- totaux_mongodb.sql - PROPRIETAIRE, lecture seule : totaux attendus dans MongoDB.
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 200 TRIMOUT ON TAB OFF
WHENEVER SQLERROR EXIT FAILURE
SELECT 'commandes ' || p.id_site || ' ' || c.statut || ' ' || COUNT(*) || ' ' || SUM(c.nb_places) || ' ' || TO_CHAR(SUM(c.montant), 'FM9999999990.00')
  FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier GROUP BY p.id_site, c.statut ORDER BY p.id_site, c.statut;
SELECT 'paniers ' || id_site || ' ' || COUNT(*) || ' ' || SUM(capacite) FROM PANIER GROUP BY id_site ORDER BY id_site;
EXIT
