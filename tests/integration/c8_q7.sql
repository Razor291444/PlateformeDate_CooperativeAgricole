-- c8_q7.sql - PROPRIETAIRE, lecture seule : Q7 de Yasmine, version de la PR 83 (places
-- CUMULEES par client et panier). La requete correlee, sans sa limite de 30 lignes, est
-- comparee a un calcul independant par fonction de fenetrage, dans les deux sens.
-- L'ancienne Q7, mesuree par Amine (03_q7_avant, 04_q7_apres), prenait la plus grosse
-- commande seule : la derniere partie montre que ce n'est pas la meme question.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_q7 NUMBER; v_controle NUMBER; v_a NUMBER; v_b NUMBER; v_paniers NUMBER; v_paniers_q7 NUMBER; v_ancienne NUMBER; v_change NUMBER;
BEGIN
    WITH agg AS (SELECT id_panier, id_client_source, SUM(nb_places) AS total_places FROM COMMANDE WHERE statut = 'CONFIRMEE' GROUP BY id_panier, id_client_source),
    q7 AS (
        SELECT agg.id_panier, agg.id_client_source, agg.total_places
          FROM (SELECT id_panier, id_client_source, SUM(nb_places) AS total_places FROM COMMANDE WHERE statut = 'CONFIRMEE' GROUP BY id_panier, id_client_source) agg
          JOIN PANIER p ON p.id_panier = agg.id_panier
          JOIN CLIENT_SOURCE cs ON cs.id_client_source = agg.id_client_source
         WHERE agg.total_places = (SELECT MAX(a2.total_places) FROM (
                   SELECT id_client_source, SUM(nb_places) AS total_places FROM COMMANDE
                    WHERE statut = 'CONFIRMEE' AND id_panier = agg.id_panier GROUP BY id_client_source) a2)),
    controle AS (SELECT id_panier, id_client_source, total_places FROM (
        SELECT a.*, MAX(total_places) OVER (PARTITION BY id_panier) AS maxi FROM agg a) WHERE total_places = maxi),
    ancienne AS (SELECT DISTINCT id_panier, id_client_source FROM (
        SELECT id_panier, id_client_source, nb_places, MAX(nb_places) OVER (PARTITION BY id_panier) AS maxi FROM COMMANDE WHERE statut = 'CONFIRMEE') WHERE nb_places = maxi)
    SELECT (SELECT COUNT(*) FROM q7), (SELECT COUNT(*) FROM controle),
           (SELECT COUNT(*) FROM (SELECT * FROM q7 MINUS SELECT * FROM controle)), (SELECT COUNT(*) FROM (SELECT * FROM controle MINUS SELECT * FROM q7)),
           (SELECT COUNT(DISTINCT id_panier) FROM agg), (SELECT COUNT(DISTINCT id_panier) FROM q7), (SELECT COUNT(*) FROM ancienne),
           (SELECT COUNT(DISTINCT id_panier) FROM ((SELECT id_panier, id_client_source FROM q7 MINUS SELECT * FROM ancienne) UNION ALL (SELECT * FROM ancienne MINUS SELECT id_panier, id_client_source FROM q7)))
      INTO v_q7, v_controle, v_a, v_b, v_paniers, v_paniers_q7, v_ancienne, v_change FROM DUAL;
    DBMS_OUTPUT.PUT_LINE('Q7, places cumulees : ' || v_q7 || ' meilleurs clients (ex aequo compris) pour ' || v_paniers_q7 || ' paniers sur ' || v_paniers);
    DBMS_OUTPUT.PUT_LINE('Calcul independant  : ' || v_controle || ' lignes ; differences ' || v_a || ' et ' || v_b);
    DBMS_OUTPUT.PUT_LINE('Ancienne Q7, plus grosse commande : ' || v_ancienne || ' couples client-panier ; paniers dont le resultat change : ' || v_change);
    IF v_q7 = 0 OR v_q7 <> v_controle OR v_a + v_b > 0 OR v_paniers <> v_paniers_q7 THEN
        RAISE_APPLICATION_ERROR(-20931, 'ECHEC : Q7 differe du calcul independant');
    END IF;
    DBMS_OUTPUT.PUT_LINE('C8 Q7 : tout est passe.');
END;
/
EXIT
