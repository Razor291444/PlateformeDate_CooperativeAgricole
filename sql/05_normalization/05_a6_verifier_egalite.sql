/*
 * 05_a6_verifier_egalite.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : compare TOUTES les lignes et colonnes de la vue avec le calcul direct,
 * dans les deux sens. Lecture seule. Rend une erreur (ORA-20603) au moindre ecart.
 */
SET LINESIZE 160 PAGESIZE 200 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT
PROMPT === A6, egalite entre calcul direct et vue materialisee ===
DECLARE
    v_direct NUMBER; v_vue NUMBER; v_direct_vue NUMBER; v_vue_direct NUMBER;
    v_ca NUMBER; v_nb NUMBER; v_doublons NUMBER;
BEGIN
    WITH direct AS (
        SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois, s.nom AS site,
               SUM(cmd.montant) AS ca_mensuel, COUNT(*) AS nb_commandes
          FROM COMMANDE cmd
          JOIN PANIER p ON p.id_panier = cmd.id_panier
          JOIN SITE s   ON s.id_site   = p.id_site
         WHERE cmd.statut = 'CONFIRMEE'
         GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom
    ), vue AS (
        SELECT mois, site, ca_mensuel, nb_commandes FROM MV_CA_SITE_MOIS
    )
    SELECT (SELECT COUNT(*) FROM direct), (SELECT COUNT(*) FROM vue),
           (SELECT COUNT(*) FROM (SELECT * FROM direct MINUS SELECT * FROM vue)),
           (SELECT COUNT(*) FROM (SELECT * FROM vue MINUS SELECT * FROM direct)),
           (SELECT SUM(ca_mensuel) FROM vue), (SELECT SUM(nb_commandes) FROM vue)
      INTO v_direct, v_vue, v_direct_vue, v_vue_direct, v_ca, v_nb
      FROM DUAL;
    -- MINUS supprime les doublons : on verifie donc aussi l'unicite du grain.
    SELECT COUNT(*) - COUNT(DISTINCT mois || '|' || site) INTO v_doublons FROM MV_CA_SITE_MOIS;

    DBMS_OUTPUT.PUT_LINE('Lignes, calcul direct         : ' || v_direct);
    DBMS_OUTPUT.PUT_LINE('Lignes, vue materialisee      : ' || v_vue);
    DBMS_OUTPUT.PUT_LINE('direct MINUS vue              : ' || v_direct_vue);
    DBMS_OUTPUT.PUT_LINE('vue MINUS direct              : ' || v_vue_direct);
    DBMS_OUTPUT.PUT_LINE('Doublons (mois, site)         : ' || v_doublons);
    DBMS_OUTPUT.PUT_LINE('Total vue : ' || v_nb || ' commandes, montant ' || v_ca);
    IF v_direct <> v_vue OR v_direct_vue + v_vue_direct + v_doublons > 0 OR v_vue = 0 THEN
        RAISE_APPLICATION_ERROR(-20603, 'ECART entre la vue et le calcul direct');
    END IF;
    DBMS_OUTPUT.PUT_LINE('RESULTAT : identiques.');
END;
/
WHENEVER SQLERROR CONTINUE
