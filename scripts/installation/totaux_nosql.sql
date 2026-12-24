-- totaux_nosql.sql - PROPRIETAIRE, lecture seule : valeurs attendues dans MongoDB et Neo4j.
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 200 TRIMOUT ON TAB OFF
WHENEVER SQLERROR EXIT FAILURE
SELECT 'commandes ' || p.id_site || ' ' || c.statut || ' ' || COUNT(*) || ' ' || SUM(c.nb_places) || ' ' || TO_CHAR(SUM(c.montant), 'FM9999999990.00')
  FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier GROUP BY p.id_site, c.statut ORDER BY p.id_site, c.statut;
SELECT 'paniers ' || id_site || ' ' || COUNT(*) || ' ' || SUM(capacite) FROM PANIER GROUP BY id_site ORDER BY id_site;
-- Graphe : une personne, un panier, un seul achat meme apres plusieurs commandes confirmees
SELECT 'graphe achats ' || COUNT(*) || ' personnes ' || COUNT(DISTINCT id_personne) || ' paniers ' || MAX((SELECT COUNT(*) FROM PANIER))
  FROM (SELECT DISTINCT cs.id_personne, c.id_panier FROM COMMANDE c JOIN CLIENT_SOURCE cs ON cs.id_client_source = c.id_client_source WHERE c.statut = 'CONFIRMEE');
-- Meme question que 02_recommander.cypher (Amine), posee en SQL
WITH achat AS (SELECT DISTINCT cs.id_personne, c.id_panier FROM COMMANDE c JOIN CLIENT_SOURCE cs ON cs.id_client_source = c.id_client_source WHERE c.statut = 'CONFIRMEE'),
     client AS (SELECT id_personne, COUNT(*) AS nb FROM achat GROUP BY id_personne ORDER BY nb DESC, id_personne FETCH FIRST 1 ROW ONLY),
     voisin AS (SELECT DISTINCT b.id_personne FROM client k JOIN achat a ON a.id_personne = k.id_personne
                  JOIN achat b ON b.id_panier = a.id_panier AND b.id_personne <> k.id_personne),
     reco AS (SELECT a.id_panier, COUNT(*) AS n FROM voisin v JOIN achat a ON a.id_personne = v.id_personne JOIN PANIER p ON p.id_panier = a.id_panier
               WHERE p.debut >= TIMESTAMP '2026-12-24 00:00:00'
                 AND NOT EXISTS (SELECT 1 FROM achat x JOIN client k ON k.id_personne = x.id_personne WHERE x.id_panier = a.id_panier)
               GROUP BY a.id_panier ORDER BY n DESC, a.id_panier FETCH FIRST 5 ROWS ONLY)
SELECT 'reco ' || (SELECT id_personne || ',' || nb FROM client) || ',' || p.libelle || ',' || s.ville || ',' || TO_CHAR(p.debut, 'YYYY-MM-DD"T"HH24:MI:SS') || ',' || r.n
  FROM reco r JOIN PANIER p ON p.id_panier = r.id_panier JOIN SITE s ON s.id_site = p.id_site ORDER BY r.n DESC, r.id_panier;
EXIT
