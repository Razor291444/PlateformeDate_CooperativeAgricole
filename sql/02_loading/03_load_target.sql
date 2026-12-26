/*
 * 03_load_target.sql
 * Transformation des tables STG_* vers les 6 tables cibles du schéma Oracle.
 * Pré-requis : 01_schema_oracle.sql exécuté, tables STG_* remplies.
 *
 * Ordre de chargement (respecte les FK) :
 *   SITE → PERSONNE → CLIENT_SOURCE → PANIER → GROUPE → COMMANDE
 *
 * Stratégie :
 *   - Les 354 commandes invalides (panier inexistant / montant < 0 / date > début)
 *     sont exclues. Elles figurent dans data/rejected/commandes_rejetees.csv.
 *   - Les triggers TRG_CMD_R08 et TRG_CMD_CAPACITE sont désactivés pendant le bulk
 *     (R08 violations déjà filtrées ; sur-réservation historique doit être chargée pour C7).
 *   - La déduplication PERSONNE se fait par LOWER(TRIM(email)).
 *   - Les clients sans email → chacun reçoit sa propre PERSONNE.
 */

SET ECHO ON
SET FEEDBACK ON
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Table temporaire pour le mapping client → personne
BEGIN EXECUTE IMMEDIATE 'DROP TABLE TMP_CLIENT_PERSONNE PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
CREATE GLOBAL TEMPORARY TABLE TMP_CLIENT_PERSONNE (
    id_client_source NUMBER(19,0),
    id_personne      NUMBER(19,0)
) ON COMMIT PRESERVE ROWS;

-- ================================================================
-- 1. SITE (4 lignes, depuis STG_FERMES)
-- ================================================================
PROMPT
PROMPT === 1. Chargement SITE ===

INSERT INTO SITE (id_site, nom, ville, role)
SELECT id_ferme,
       nom,
       ville,
       CASE
           WHEN LOWER(TRIM(role)) IN ('siège', 'siege') THEN 'SIEGE'
           WHEN LOWER(TRIM(role)) = 'site'              THEN 'SITE'
       END
  FROM STG_FERMES
 ORDER BY id_ferme;

PROMPT Sites insérés :
SELECT id_site, nom, ville, role FROM SITE ORDER BY id_site;

-- ================================================================
-- 2. PERSONNE (déduplication par email normalisé)
-- ================================================================
PROMPT
PROMPT === 2. Chargement PERSONNE ===

-- 2a. Une PERSONNE par email distinct non-null
INSERT INTO PERSONNE (courriel_normalise)
SELECT DISTINCT LOWER(TRIM(email))
  FROM STG_CLIENTS
 WHERE TRIM(email) IS NOT NULL;

DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM PERSONNE WHERE courriel_normalise IS NOT NULL;
    DBMS_OUTPUT.PUT_LINE('Personnes avec email : ' || v_nb);
END;
/

-- 2b. Une PERSONNE par client sans email
DECLARE
    v_id_personne NUMBER;
    v_count       NUMBER := 0;
BEGIN
    FOR r IN (
        SELECT id_client
          FROM STG_CLIENTS
         WHERE TRIM(email) IS NULL
         ORDER BY id_client
    ) LOOP
        INSERT INTO PERSONNE (courriel_normalise) VALUES (NULL)
        RETURNING id_personne INTO v_id_personne;

        INSERT INTO TMP_CLIENT_PERSONNE (id_client_source, id_personne)
        VALUES (r.id_client, v_id_personne);

        v_count := v_count + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Personnes sans email : ' || v_count);
END;
/

-- 2c. Mapping des clients avec email → PERSONNE
INSERT INTO TMP_CLIENT_PERSONNE (id_client_source, id_personne)
SELECT c.id_client, p.id_personne
  FROM STG_CLIENTS c
  JOIN PERSONNE p ON p.courriel_normalise = LOWER(TRIM(c.email))
 WHERE TRIM(c.email) IS NOT NULL;

PROMPT Mapping client → personne :
SELECT COUNT(*) AS nb_mappings FROM TMP_CLIENT_PERSONNE;

-- ================================================================
-- 3. CLIENT_SOURCE (20 537 lignes)
-- ================================================================
PROMPT
PROMPT === 3. Chargement CLIENT_SOURCE ===

INSERT INTO CLIENT_SOURCE (
    id_client_source, id_site_origine, id_personne,
    nom_source, prenom_source, email_source,
    telephone_source, ville_source, date_inscription_source
)
SELECT c.id_client,
       c.id_ferme,
       m.id_personne,
       c.nom,
       c.prenom,
       c.email,
       c.telephone,
       c.ville,
       TO_TIMESTAMP(c.date_inscription, 'YYYY-MM-DD')
  FROM STG_CLIENTS c
  JOIN TMP_CLIENT_PERSONNE m ON m.id_client_source = c.id_client;

PROMPT Client_source insérés :
SELECT COUNT(*) AS nb_client_source FROM CLIENT_SOURCE;

-- ================================================================
-- 4. PANIER (22 857 lignes)
-- ================================================================
PROMPT
PROMPT === 4. Chargement PANIER ===

INSERT INTO PANIER (
    id_panier, id_site, libelle, categorie,
    debut, duree_minutes, capacite, prix_unitaire
)
SELECT id_panier,
       id_ferme,
       libelle,
       categorie,
       TO_TIMESTAMP(debut, 'YYYY-MM-DD HH24:MI:SS'),
       duree_minutes,
       capacite,
       prix_unitaire
  FROM STG_PANIERS;

PROMPT Paniers insérés :
SELECT COUNT(*) AS nb_paniers FROM PANIER;

-- ================================================================
-- 5. GROUPE (depuis les id_groupe distincts non-null des commandes valides)
-- ================================================================
PROMPT
PROMPT === 5. Chargement GROUPE ===

INSERT INTO GROUPE (id_groupe)
SELECT DISTINCT TO_NUMBER(REGEXP_REPLACE(TRIM(id_groupe), '[^0-9]', ''))
  FROM STG_COMMANDES
 WHERE TRIM(id_groupe) IS NOT NULL
   AND montant >= 0
   AND EXISTS (SELECT 1 FROM PANIER p WHERE p.id_panier = STG_COMMANDES.id_panier)
   AND NOT EXISTS (
       SELECT 1 FROM STG_PANIERS sp
        WHERE sp.id_panier = STG_COMMANDES.id_panier
          AND TO_TIMESTAMP(STG_COMMANDES.date_commande, 'YYYY-MM-DD HH24:MI:SS')
            > TO_TIMESTAMP(sp.debut,                     'YYYY-MM-DD HH24:MI:SS')
   );

PROMPT Groupes insérés :
SELECT COUNT(*) AS nb_groupes FROM GROUPE;

-- ================================================================
-- 6. COMMANDE (exclut les 354 rejets)
-- ================================================================
PROMPT
PROMPT === 6. Chargement COMMANDE ===
PROMPT     Desactivation des triggers pour le bulk load...

ALTER TRIGGER TRG_CMD_R08      DISABLE;
ALTER TRIGGER TRG_CMD_CAPACITE DISABLE;

BEGIN
    INSERT INTO COMMANDE (
        id_commande, id_client_source, id_panier, id_groupe,
        date_commande, nb_places, montant, statut
    )
    SELECT c.id_commande,
           c.id_client,
           c.id_panier,
           CASE WHEN TRIM(c.id_groupe) IS NOT NULL
                THEN TO_NUMBER(REGEXP_REPLACE(TRIM(c.id_groupe), '[^0-9]', ''))
                ELSE NULL
           END,
           TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS'),
           c.nb_places,
           c.montant,
           c.statut
      FROM STG_COMMANDES c
     WHERE c.montant >= 0
       AND EXISTS (SELECT 1 FROM PANIER p WHERE p.id_panier = c.id_panier)
       AND NOT EXISTS (
           SELECT 1 FROM STG_PANIERS sp
            WHERE sp.id_panier = c.id_panier
              AND TO_TIMESTAMP(c.date_commande, 'YYYY-MM-DD HH24:MI:SS')
                > TO_TIMESTAMP(sp.debut,         'YYYY-MM-DD HH24:MI:SS')
       );

    DBMS_OUTPUT.PUT_LINE('Commandes inserees : ' || SQL%ROWCOUNT);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERREUR insertion COMMANDE : ' || SQLERRM);
        EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_CMD_R08 ENABLE';
        EXECUTE IMMEDIATE 'ALTER TRIGGER TRG_CMD_CAPACITE ENABLE';
        RAISE;
END;
/

SELECT COUNT(*) AS nb_commandes FROM COMMANDE;

PROMPT     Reactivation des triggers...
ALTER TRIGGER TRG_CMD_R08      ENABLE;
ALTER TRIGGER TRG_CMD_CAPACITE ENABLE;

-- ================================================================
-- 7. Vérifications rapides
-- ================================================================
PROMPT
PROMPT === Comptages finaux ===
SELECT 'SITE'          AS table_name, COUNT(*) AS nb FROM SITE          UNION ALL
SELECT 'PERSONNE',                    COUNT(*)       FROM PERSONNE      UNION ALL
SELECT 'CLIENT_SOURCE',               COUNT(*)       FROM CLIENT_SOURCE UNION ALL
SELECT 'PANIER',                      COUNT(*)       FROM PANIER        UNION ALL
SELECT 'GROUPE',                      COUNT(*)       FROM GROUPE        UNION ALL
SELECT 'COMMANDE',                    COUNT(*)       FROM COMMANDE;

COMMIT;

PROMPT
PROMPT === Chargement terminé avec succès ===
