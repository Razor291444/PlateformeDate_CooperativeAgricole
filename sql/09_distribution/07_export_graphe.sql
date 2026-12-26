-- D7 : export des paniers et des achats pour Neo4j, en deux fichiers CSV.
-- Les personnes sont reduites a un numero : ni nom, ni e-mail, ni telephone.
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 300 TRIMSPOOL ON TAB OFF TERMOUT OFF ARRAYSIZE 1000
WHENEVER SQLERROR EXIT SQL.SQLCODE
SPOOL /tmp/paniers_graphe.csv
SELECT 'id_panier,libelle,categorie,ville,debut' FROM dual;
SELECT p.id_panier || ',' || p.libelle || ',' || p.categorie || ',' || s.ville || ',' || TO_CHAR(p.debut, 'YYYY-MM-DD"T"HH24:MI:SS') FROM PANIER p JOIN SITE s ON s.id_site = p.id_site;
SPOOL OFF
SPOOL /tmp/achats_graphe.csv
SELECT 'id_personne,id_panier' FROM dual;
SELECT DISTINCT cs.id_personne || ',' || c.id_panier FROM COMMANDE c JOIN CLIENT_SOURCE cs ON cs.id_client_source = c.id_client_source WHERE c.statut = 'CONFIRMEE';
SPOOL OFF
EXIT