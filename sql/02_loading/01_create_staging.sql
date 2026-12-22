/*
 * 01_create_staging.sql
 * Crée les tables de staging (sans contraintes) pour accueillir les CSV bruts.
 * À exécuter APRÈS le DDL 01_schema_oracle.sql de Ruben.
 * Pré-requis : connecté au même schéma Oracle que les tables cibles.
 *
 * Ordre d'exécution global :
 *   1. sql/01_schema/01_schema_oracle.sql   (schéma cible)
 *   2. staging/01_create_staging.sql         (CE FICHIER)
 *   3. sqlldr pour chaque .ctl              (chargement CSV → staging)
 *   4. chargement/02_audit_rejets.sql       (audit + rejets)
 *   5. chargement/03_load_target.sql        (transformation → tables cibles)
 *   6. chargement/04_verify.sql             (vérification post-chargement)
 */

SET ECHO ON
SET FEEDBACK ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Nettoyage si re-exécution
BEGIN EXECUTE IMMEDIATE 'DROP TABLE STG_COMMANDES PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE STG_PANIERS PURGE';   EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE STG_CLIENTS PURGE';   EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE STG_FERMES PURGE';    EXCEPTION WHEN OTHERS THEN NULL; END;
/

CREATE TABLE STG_FERMES (
    id_ferme        NUMBER,
    nom             VARCHAR2(200 CHAR),
    ville           VARCHAR2(200 CHAR),
    role            VARCHAR2(50 CHAR)
);

CREATE TABLE STG_CLIENTS (
    id_client       NUMBER,
    nom             VARCHAR2(200 CHAR),
    prenom          VARCHAR2(200 CHAR),
    email           VARCHAR2(400 CHAR),
    telephone       VARCHAR2(50 CHAR),
    ville           VARCHAR2(200 CHAR),
    id_ferme        NUMBER,
    date_inscription VARCHAR2(20 -- chargé en texte puis converti
    )
);

CREATE TABLE STG_PANIERS (
    id_panier       NUMBER,
    libelle         VARCHAR2(400 CHAR),
    categorie       VARCHAR2(100 CHAR),
    id_ferme        NUMBER,
    debut           VARCHAR2(30),
    duree_minutes   NUMBER,
    capacite        NUMBER,
    prix_unitaire   NUMBER(12,2)
);

CREATE TABLE STG_COMMANDES (
    id_commande     NUMBER,
    id_client       NUMBER,
    id_panier       NUMBER,
    date_commande   VARCHAR2(30),
    nb_places       NUMBER,
    montant         NUMBER(12,2),
    statut          VARCHAR2(20 CHAR),
    id_groupe       VARCHAR2(20 CHAR)
);

PROMPT === Tables de staging créées ===
SELECT table_name, num_rows
  FROM user_tables
 WHERE table_name LIKE 'STG_%'
 ORDER BY table_name;
