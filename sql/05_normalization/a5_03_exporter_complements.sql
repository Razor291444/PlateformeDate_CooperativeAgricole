/*
 * a5_03_exporter_complements.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : ce que le fichier a plat NE contient PAS, une table par fichier. Lance par
 * a5_exporter.sh.   @a5_03_exporter_complements.sql <dossier>
 *
 * Une ligne est ici si aucune commande chargee ne la porte. Pour PERSONNE, une ligne
 * ayant un parrain est aussi exportee : id_personne_parrain n'est pas dans le fichier
 * a plat. Meme format CSV que a5_02 ; un fichier peut n'avoir que son en-tete.
 */
SET ECHO OFF VERIFY OFF FEEDBACK OFF HEADING OFF PAGESIZE 0 LINESIZE 4000 TRIMSPOOL ON
SET TAB OFF TERMOUT OFF DEFINE ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
WHENEVER OSERROR EXIT FAILURE
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
-- Tous les textes sont entre guillemets, sauf NULL.
SPOOL &1/a5_complement_site.csv
SELECT 'id_site,nom,ville,role' FROM DUAL;
SELECT TO_CHAR(id_site, 'TM9') || ',"' || REPLACE(nom, '"', '""') || '","' || REPLACE(ville, '"', '""') || '",' || role
  FROM SITE s
 WHERE NOT EXISTS (SELECT 1 FROM V_A5_COMMANDE_PLATE v WHERE v.client_site_id = s.id_site)
   AND NOT EXISTS (SELECT 1 FROM V_A5_COMMANDE_PLATE v WHERE v.panier_site_id = s.id_site)
 ORDER BY id_site;
SPOOL &1/a5_complement_personne.csv
SELECT 'id_personne,courriel_normalise,id_personne_parrain' FROM DUAL;
SELECT TO_CHAR(id_personne, 'TM9') || ',' || NVL2(courriel_normalise, '"' || REPLACE(courriel_normalise, '"', '""') || '"', NULL)
    || ',' || TO_CHAR(id_personne_parrain, 'TM9')
  FROM PERSONNE p
 WHERE id_personne_parrain IS NOT NULL
    OR NOT EXISTS (SELECT 1 FROM V_A5_COMMANDE_PLATE v WHERE v.id_personne = p.id_personne)
 ORDER BY id_personne;
SPOOL &1/a5_complement_client_source.csv
SELECT 'id_client_source,id_site_origine,id_personne,nom_source,prenom_source,email_source,telephone_source,ville_source,date_inscription_source' FROM DUAL;
SELECT TO_CHAR(id_client_source, 'TM9') || ',' || TO_CHAR(id_site_origine, 'TM9') || ',' || TO_CHAR(id_personne, 'TM9')
    || ',' || NVL2(nom_source, '"' || REPLACE(nom_source, '"', '""') || '"', NULL)
    || ',' || NVL2(prenom_source, '"' || REPLACE(prenom_source, '"', '""') || '"', NULL)
    || ',' || NVL2(email_source, '"' || REPLACE(email_source, '"', '""') || '"', NULL)
    || ',' || NVL2(telephone_source, '"' || REPLACE(telephone_source, '"', '""') || '"', NULL)
    || ',' || NVL2(ville_source, '"' || REPLACE(ville_source, '"', '""') || '"', NULL)
    || ',' || TO_CHAR(date_inscription_source, 'YYYY-MM-DD HH24:MI:SS')
  FROM CLIENT_SOURCE c
 WHERE NOT EXISTS (SELECT 1 FROM COMMANDE o WHERE o.id_client_source = c.id_client_source)
 ORDER BY id_client_source;
SPOOL &1/a5_complement_panier.csv
SELECT 'id_panier,id_site,libelle,categorie,debut,duree_minutes,capacite,prix_unitaire' FROM DUAL;
SELECT TO_CHAR(id_panier, 'TM9') || ',' || TO_CHAR(id_site, 'TM9') || ',"' || REPLACE(libelle, '"', '""')
    || '","' || REPLACE(categorie, '"', '""') || '",' || TO_CHAR(debut, 'YYYY-MM-DD HH24:MI:SS')
    || ',' || TO_CHAR(duree_minutes, 'TM9') || ',' || TO_CHAR(capacite, 'TM9') || ',' || TO_CHAR(prix_unitaire, 'FM9999999990.00')
  FROM PANIER p
 WHERE NOT EXISTS (SELECT 1 FROM COMMANDE o WHERE o.id_panier = p.id_panier)
 ORDER BY id_panier;
SPOOL &1/a5_complement_groupe.csv
SELECT 'id_groupe' FROM DUAL;
SELECT TO_CHAR(id_groupe, 'TM9') FROM GROUPE g
 WHERE NOT EXISTS (SELECT 1 FROM COMMANDE o WHERE o.id_groupe = g.id_groupe)
 ORDER BY id_groupe;
SPOOL OFF
EXIT
