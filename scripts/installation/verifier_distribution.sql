/*
 * verifier_distribution.sql - PROPRIETAIRE, lecture seule : la vue globale, lue par les
 * trois liens, redonne exactement COMMANDE. MINUS ignore les doublons : le nombre de
 * lignes et de numeros distincts est donc controle aussi.
 *
 * Les fragments sont des copies prises pendant l'installation. Apres de nouvelles
 * commandes, un ecart ici est normal : rien ne les met a jour automatiquement.
 */
SET SERVEROUTPUT ON FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_centrale NUMBER; v_globale NUMBER; v_numeros NUMBER; v_manquantes NUMBER; v_en_trop NUMBER; v_mal_placees NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_centrale FROM COMMANDE;
    SELECT COUNT(*), COUNT(DISTINCT id_commande) INTO v_globale, v_numeros FROM V_COMMANDE_GLOBALE;
    SELECT COUNT(*) INTO v_manquantes FROM (
        SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier MINUS SELECT * FROM V_COMMANDE_GLOBALE);
    SELECT COUNT(*) INTO v_en_trop FROM (
        SELECT * FROM V_COMMANDE_GLOBALE MINUS SELECT p.id_site, c.* FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier);
    SELECT COUNT(*) INTO v_mal_placees FROM V_COMMANDE_GLOBALE g JOIN PANIER p ON p.id_panier = g.id_panier WHERE p.id_site <> g.id_site;
    DBMS_OUTPUT.PUT_LINE('Vue globale : ' || v_globale || ' lignes, ' || v_numeros || ' numeros distincts ; COMMANDE : ' || v_centrale);
    DBMS_OUTPUT.PUT_LINE('Manquantes ' || v_manquantes || ', en trop ' || v_en_trop || ', sur le mauvais site ' || v_mal_placees);
    IF v_centrale = 0 OR v_globale <> v_centrale OR v_numeros <> v_centrale OR v_manquantes + v_en_trop + v_mal_placees > 0 THEN
        RAISE_APPLICATION_ERROR(-20910, 'Les fragments ne redonnent pas COMMANDE (copies anciennes, ou defaut)');
    END IF;
    COMMIT;     -- ferme la transaction ouverte par la lecture des liens
    DBMS_OUTPUT.PUT_LINE('Distribution : les 5 controles sont passes.');
END;
/
EXIT
