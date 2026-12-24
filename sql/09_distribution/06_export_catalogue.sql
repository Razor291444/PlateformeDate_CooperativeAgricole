-- D7 : export du catalogue des paniers pour MongoDB, un panier JSON par ligne.
-- Aucune donnee client. Fichier cree dans le conteneur : /tmp/catalogue.json
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 1000 TRIMSPOOL ON TAB OFF TERMOUT OFF ARRAYSIZE 1000
WHENEVER SQLERROR EXIT SQL.SQLCODE
SPOOL /tmp/catalogue.json
SELECT JSON_OBJECT(
         '_id' VALUE p.id_panier,
         'libelle' VALUE p.libelle,
         'categorie' VALUE p.categorie,
         'site' VALUE JSON_OBJECT('id' VALUE s.id_site, 'nom' VALUE s.nom, 'ville' VALUE s.ville),
         'debut' VALUE JSON_OBJECT('$date' VALUE TO_CHAR(p.debut, 'YYYY-MM-DD"T"HH24:MI:SS"Z"')),
         'duree_minutes' VALUE p.duree_minutes,
         'prix' VALUE p.prix_unitaire,
         'places' VALUE JSON_OBJECT('capacite' VALUE p.capacite, 'restantes' VALUE p.capacite - NVL(v.vendues, 0)))
  FROM PANIER p
  JOIN SITE s ON s.id_site = p.id_site
  LEFT JOIN (SELECT id_panier, SUM(nb_places) AS vendues FROM COMMANDE WHERE statut = 'CONFIRMEE' GROUP BY id_panier) v ON v.id_panier = p.id_panier;
SPOOL OFF
EXIT