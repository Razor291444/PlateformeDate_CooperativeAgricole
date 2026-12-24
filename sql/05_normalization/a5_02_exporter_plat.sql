/*
 * a5_02_exporter_plat.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : ecrit V_A5_COMMANDE_PLATE en CSV. Lance par a5_exporter.sh, qui fixe NLS_LANG.
 *   @a5_02_exporter_plat.sql <fichier> COMPLET|EXTRAIT
 *
 * UTF-8, en-tete, virgule, fin de ligne LF, tri par id_commande. Dates
 * AAAA-MM-JJ HH:MM:SS, point decimal, identifiants ecrits en entier.
 * NULL = champ vide sans guillemets. Un texte est mis entre guillemets s'il contient
 * une virgule, un guillemet, un saut de ligne ou un espace au bord ; un guillemet
 * interne est double (RFC 4180).
 *
 * EXTRAIT : 25 lignes au plus, cinq par cas (premieres commandes, avec groupe, client
 * sans courriel, personne ayant plusieurs clients, sites d'origine et du panier distincts).
 */
SET ECHO OFF VERIFY OFF FEEDBACK OFF HEADING OFF PAGESIZE 0 LINESIZE 4000 TRIMSPOOL ON
SET TAB OFF TERMOUT OFF ARRAYSIZE 2000 DEFINE ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
WHENEVER OSERROR EXIT FAILURE
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
SPOOL &1
SELECT 'id_commande,commande_date,commande_nb_places,commande_montant,commande_statut,id_groupe,'
    || 'id_client_source,client_nom,client_prenom,client_email_source,client_telephone,client_ville,client_date_inscription,'
    || 'id_personne,personne_courriel_normalise,'
    || 'client_site_id,client_site_nom,client_site_ville,client_site_role,'
    || 'id_panier,panier_libelle,panier_categorie,panier_debut,panier_duree_minutes,panier_capacite,panier_prix_unitaire,'
    || 'panier_site_id,panier_site_nom,panier_site_ville,panier_site_role'
  FROM DUAL;
WITH
FUNCTION t(v VARCHAR2) RETURN VARCHAR2 IS       -- texte
    PRAGMA UDF;
BEGIN
    IF INSTR(v, ',') > 0 OR INSTR(v, '"') > 0 OR INSTR(v, CHR(10)) > 0 OR INSTR(v, CHR(13)) > 0
       OR v LIKE ' %' OR v LIKE '% ' THEN
        RETURN '"' || REPLACE(v, '"', '""') || '"';
    END IF;
    RETURN v;
END;
FUNCTION n(v NUMBER) RETURN VARCHAR2 IS         -- entier, tous les chiffres
    PRAGMA UDF;
BEGIN
    RETURN TO_CHAR(v, 'TM9');
END;
SELECT n(id_commande) || ',' || TO_CHAR(commande_date, 'YYYY-MM-DD HH24:MI:SS') || ',' || n(commande_nb_places)
    || ',' || TO_CHAR(commande_montant, 'FM9999999990.00') || ',' || t(commande_statut) || ',' || n(id_groupe)
    || ',' || n(id_client_source) || ',' || t(client_nom) || ',' || t(client_prenom) || ',' || t(client_email_source)
    || ',' || t(client_telephone) || ',' || t(client_ville) || ',' || TO_CHAR(client_date_inscription, 'YYYY-MM-DD HH24:MI:SS')
    || ',' || n(id_personne) || ',' || t(personne_courriel_normalise)
    || ',' || n(client_site_id) || ',' || t(client_site_nom) || ',' || t(client_site_ville) || ',' || t(client_site_role)
    || ',' || n(id_panier) || ',' || t(panier_libelle) || ',' || t(panier_categorie)
    || ',' || TO_CHAR(panier_debut, 'YYYY-MM-DD HH24:MI:SS') || ',' || n(panier_duree_minutes) || ',' || n(panier_capacite)
    || ',' || TO_CHAR(panier_prix_unitaire, 'FM9999999990.00')
    || ',' || n(panier_site_id) || ',' || t(panier_site_nom) || ',' || t(panier_site_ville) || ',' || t(panier_site_role)
  FROM V_A5_COMMANDE_PLATE v
 WHERE '&2' = 'COMPLET'
    OR ('&2' = 'EXTRAIT' AND id_commande IN (
          SELECT id_commande FROM (SELECT id_commande FROM COMMANDE ORDER BY 1 FETCH FIRST 5 ROWS ONLY)
          UNION SELECT id_commande FROM (SELECT id_commande FROM COMMANDE WHERE id_groupe IS NOT NULL ORDER BY 1 FETCH FIRST 5 ROWS ONLY)
          UNION SELECT id_commande FROM (SELECT o.id_commande FROM COMMANDE o JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
                                          WHERE c.email_source IS NULL ORDER BY 1 FETCH FIRST 5 ROWS ONLY)
          UNION SELECT id_commande FROM (SELECT o.id_commande FROM COMMANDE o JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
                                          WHERE c.id_personne IN (SELECT id_personne FROM CLIENT_SOURCE GROUP BY id_personne HAVING COUNT(*) > 1)
                                          ORDER BY 1 FETCH FIRST 5 ROWS ONLY)
          UNION SELECT id_commande FROM (SELECT o.id_commande FROM COMMANDE o JOIN CLIENT_SOURCE c ON c.id_client_source = o.id_client_source
                                          JOIN PANIER p ON p.id_panier = o.id_panier WHERE c.id_site_origine <> p.id_site
                                          ORDER BY 1 FETCH FIRST 5 ROWS ONLY)))
 ORDER BY v.id_commande
/
SPOOL OFF
EXIT
