-- C3 : le panier du jeu fourni le plus sur-reserve, et sa plus petite commande
BEGIN
  SELECT MIN(id_panier) KEEP (DENSE_RANK LAST ORDER BY exces) INTO :panier
    FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
            FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
           WHERE c.statut = 'CONFIRMEE' GROUP BY p.id_panier, p.capacite);
  SELECT MIN(id_commande) KEEP (DENSE_RANK FIRST ORDER BY nb_places) INTO :commande
    FROM COMMANDE WHERE id_panier = :panier AND statut = 'CONFIRMEE';
END;
/
SELECT p.id_panier, p.capacite, SUM(c.nb_places) AS confirmees, SUM(c.nb_places) - p.capacite AS exces
  FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
 WHERE p.id_panier = :panier GROUP BY p.id_panier, p.capacite;
-- Annulation acceptee, meme si le panier reste au-dessus de sa capacite
UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = :commande;
SELECT p.id_panier, p.capacite, SUM(c.nb_places) AS confirmees, SUM(c.nb_places) - p.capacite AS exces
  FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
 WHERE p.id_panier = :panier GROUP BY p.id_panier, p.capacite;
-- Reconfirmer serait une nouvelle reservation : refus
UPDATE COMMANDE SET statut = 'CONFIRMEE' WHERE id_commande = :commande;
-- Les donnees historiques ne sont pas modifiees
ROLLBACK;
