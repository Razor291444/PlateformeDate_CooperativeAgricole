/*
 * 02_a6_creer_vue.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : denormalisation. MV_CA_SITE_MOIS stocke, par mois et par nom de site,
 * le chiffre d'affaires et le nombre des commandes CONFIRMEE.
 *
 * Definition d'Amine, reprise sans changement :
 *   sql/07_performance/08_vue_materialisee_apres.sql, commit 5a7e679.
 * Differences : aucun DROP ; le script s'arrete si le nom est deja pris, ou si
 * deux sites portent le meme nom (ils seraient additionnes sur une seule ligne).
 *
 * Droits : CREATE MATERIALIZED VIEW et CREATE TABLE. Aucun GRANT n'est donne : la
 * vue n'herite pas de la securite par ligne des tables.
 */
SET LINESIZE 160 PAGESIZE 200 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb FROM USER_OBJECTS WHERE object_name = 'MV_CA_SITE_MOIS';
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20601, 'MV_CA_SITE_MOIS existe deja : rien n''est modifie');
    END IF;
    SELECT COUNT(*) - COUNT(DISTINCT nom) INTO v_nb FROM SITE;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20602, 'Noms de sites en double : le grain (mois, nom) est ambigu');
    END IF;
END;
/

SET TIMING ON
PROMPT
PROMPT === A6, construction initiale ===
CREATE MATERIALIZED VIEW MV_CA_SITE_MOIS
    BUILD IMMEDIATE
    REFRESH COMPLETE ON DEMAND
AS
SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois,
       s.nom AS site,
       SUM(cmd.montant) AS ca_mensuel,
       COUNT(*) AS nb_commandes
  FROM COMMANDE cmd
  JOIN PANIER p ON p.id_panier = cmd.id_panier
  JOIN SITE s   ON s.id_site   = p.id_site
 WHERE cmd.statut = 'CONFIRMEE'
 GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom;
SET TIMING OFF

WHENEVER SQLERROR CONTINUE
