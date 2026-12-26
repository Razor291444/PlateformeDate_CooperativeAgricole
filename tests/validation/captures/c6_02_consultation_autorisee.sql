-- C6 : l'analyste lit les deux vues de son role
SET FEEDBACK 6
SELECT role FROM SESSION_ROLES;
SELECT ville, categorie, mois, commandes_confirmees, places_confirmees, chiffre_affaires
  FROM COOP_C6.V_STAT_VENTES ORDER BY id_site;
SELECT ville, libelle, capacite, places_confirmees, places_restantes
  FROM COOP_C6.V_PANIER_DISPO ORDER BY id_site;
-- Tout ce qu'il peut voir du schema COOP_C6 : ces deux vues, sans colonne personnelle
SELECT object_type, object_name FROM ALL_OBJECTS WHERE owner = 'COOP_C6' ORDER BY 2;
SELECT COUNT(*) AS colonnes_personnelles FROM ALL_TAB_COLUMNS WHERE owner = 'COOP_C6'
   AND (column_name LIKE '%NOM%' OR column_name LIKE '%EMAIL%' OR column_name LIKE '%TELEPHONE%');
