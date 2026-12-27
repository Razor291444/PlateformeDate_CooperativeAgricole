-- ADR-03 : combien de commandes viennent d'un client rattache a un autre site ?
-- A lancer avec COOP. Lecture seule. Attendu : 369745, 23296, 6.3
SELECT COUNT(*) AS commandes, SUM(CASE WHEN cs.id_site_origine <> p.id_site THEN 1 ELSE 0 END) AS autre_site, ROUND(100 * AVG(CASE WHEN cs.id_site_origine <> p.id_site THEN 1 ELSE 0 END), 1) AS pourcentage FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier JOIN CLIENT_SOURCE cs ON cs.id_client_source = c.id_client_source;
