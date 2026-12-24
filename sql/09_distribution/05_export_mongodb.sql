-- D6 : export des commandes pour MongoDB, une commande JSON par ligne.
-- Aucun nom, e-mail ni telephone. Fichier cree dans le conteneur : /tmp/commandes.json
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 LINESIZE 1000 TRIMSPOOL ON TAB OFF TERMOUT OFF ARRAYSIZE 1000
WHENEVER SQLERROR EXIT SQL.SQLCODE
SPOOL /tmp/commandes.json
SELECT JSON_OBJECT(
         '_id' VALUE c.id_commande,
         'id_site' VALUE p.id_site,
         'id_personne' VALUE cs.id_personne,
         'id_panier' VALUE c.id_panier,
         'categorie' VALUE p.categorie,
         'date_commande' VALUE JSON_OBJECT('$date' VALUE TO_CHAR(c.date_commande, 'YYYY-MM-DD"T"HH24:MI:SS"Z"')),
         'nb_places' VALUE c.nb_places,
         'montant' VALUE JSON_OBJECT('$numberDecimal' VALUE TO_CHAR(c.montant, 'FM9999999990.00', 'NLS_NUMERIC_CHARACTERS=''.,''')),
         'statut' VALUE c.statut)
  FROM COMMANDE c
  JOIN PANIER p ON p.id_panier = c.id_panier
  JOIN CLIENT_SOURCE cs ON cs.id_client_source = c.id_client_source;
SPOOL OFF
EXIT