/*
 * a6_mesures_repetees.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : dix executions de chaque requete, dix actualisations completes, dans
 * une seule session. MV_CA_SITE_MOIS doit exister. Les actualisations font un COMMIT.
 *
 * Duree : temps ecoule dans la base, toutes les lignes lues, sans affichage. Ce
 * n'est donc ni A-Time, ni le temps "Elapsed" de SQL*Plus.
 * Lectures : statistiques de la session (V$MYSTAT), lecture de V$ comprise.
 * Ce n'est pas un test de charge : une session, un cache deja chaud.
 */
SET LINESIZE 160 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT
PROMPT === A6, mesures repetees (10 executions, apres un tour a blanc) ===
DECLARE
    TYPE t_txt IS TABLE OF VARCHAR2(4000);
    TYPE t_stats IS TABLE OF NUMBER INDEX BY VARCHAR2(64);
    c_direct CONSTANT VARCHAR2(2000) := q'[
        SELECT mois || site || ca_mensuel || rang FROM (
            SELECT TO_CHAR(cmd.date_commande, 'YYYY-MM') AS mois, s.nom AS site,
                   SUM(cmd.montant) AS ca_mensuel,
                   RANK() OVER (PARTITION BY TO_CHAR(cmd.date_commande, 'YYYY-MM')
                                ORDER BY SUM(cmd.montant) DESC) AS rang
              FROM COMMANDE cmd
              JOIN PANIER p ON p.id_panier = cmd.id_panier
              JOIN SITE s   ON s.id_site   = p.id_site
             WHERE cmd.statut = 'CONFIRMEE'
             GROUP BY TO_CHAR(cmd.date_commande, 'YYYY-MM'), s.nom)
         WHERE rang = 1 ORDER BY mois]';
    c_vue CONSTANT VARCHAR2(2000) := q'[
        SELECT mois || site || ca_mensuel || rang FROM (
            SELECT mois, site, ca_mensuel,
                   RANK() OVER (PARTITION BY mois ORDER BY ca_mensuel DESC) AS rang
              FROM MV_CA_SITE_MOIS)
         WHERE rang = 1 ORDER BY mois]';
    v_ref t_txt;
    m_direct NUMBER; m_vue NUMBER; m_refresh NUMBER;

    FUNCTION lire RETURN t_stats IS
        r t_stats;
    BEGIN
        FOR s IN (SELECT n.name, m.value FROM V$MYSTAT m JOIN V$STATNAME n ON n.statistic# = m.statistic#
                   WHERE n.name IN ('session logical reads', 'physical reads', 'redo size')) LOOP
            r(s.name) := s.value;
        END LOOP;
        RETURN r;
    END;
    FUNCTION ligne(p SYS.ODCINUMBERLIST, p_format VARCHAR2) RETURN VARCHAR2 IS
        a NUMBER; b NUMBER; c NUMBER;
    BEGIN
        SELECT MEDIAN(COLUMN_VALUE), MIN(COLUMN_VALUE), MAX(COLUMN_VALUE) INTO a, b, c FROM TABLE(p);
        RETURN 'mediane ' || TO_CHAR(a, p_format) || '  min ' || TO_CHAR(b, p_format) || '  max ' || TO_CHAR(c, p_format);
    END;
    FUNCTION mesurer(p_nom VARCHAR2, p_sql VARCHAR2) RETURN NUMBER IS
        v_lignes t_txt; a t_stats; b t_stats; t0 TIMESTAMP; d INTERVAL DAY TO SECOND;
        v_ms SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST(); v_log SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST();
        v_phy SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST(); v_redo SYS.ODCINUMBERLIST := SYS.ODCINUMBERLIST();
        v_med NUMBER;
    BEGIN
        FOR i IN 0 .. 10 LOOP
            a := lire; t0 := SYSTIMESTAMP;
            IF p_sql IS NULL THEN
                DBMS_MVIEW.REFRESH(list => 'MV_CA_SITE_MOIS', method => 'C', atomic_refresh => TRUE);
            ELSE
                EXECUTE IMMEDIATE p_sql BULK COLLECT INTO v_lignes;
            END IF;
            d := SYSTIMESTAMP - t0; b := lire;
            IF p_sql IS NOT NULL THEN
                IF v_ref IS NULL THEN v_ref := v_lignes; END IF;
                IF v_lignes <> v_ref OR v_lignes.COUNT = 0 THEN
                    RAISE_APPLICATION_ERROR(-20616, 'ECART : resultats differents');
                END IF;
            END IF;
            IF i > 0 THEN      -- le tour 0 (analyse de la requete) n'est pas compte
                v_ms.EXTEND; v_log.EXTEND; v_phy.EXTEND; v_redo.EXTEND;
                v_ms(i)   := (EXTRACT(MINUTE FROM d) * 60 + EXTRACT(SECOND FROM d)) * 1000;
                v_log(i)  := b('session logical reads') - a('session logical reads');
                v_phy(i)  := b('physical reads') - a('physical reads');
                v_redo(i) := (b('redo size') - a('redo size')) / 1024;
            END IF;
        END LOOP;
        DBMS_OUTPUT.PUT_LINE(p_nom);
        DBMS_OUTPUT.PUT_LINE('  duree (ms)          ' || ligne(v_ms,   '99990.00'));
        DBMS_OUTPUT.PUT_LINE('  lectures logiques   ' || ligne(v_log,  '99999990'));
        DBMS_OUTPUT.PUT_LINE('  lectures physiques  ' || ligne(v_phy,  '99999990'));
        IF p_sql IS NULL THEN DBMS_OUTPUT.PUT_LINE('  journalisation (Ko) ' || ligne(v_redo, '99999990')); END IF;
        SELECT MEDIAN(COLUMN_VALUE) INTO v_med FROM TABLE(v_ms);
        RETURN v_med;
    END;
BEGIN
    m_direct  := mesurer('Calcul direct', c_direct);
    m_vue     := mesurer('Vue materialisee', c_vue);
    m_refresh := mesurer('Actualisation complete', NULL);
    DBMS_OUTPUT.PUT_LINE('Resultats : ' || v_ref.COUNT || ' lignes, identiques a chaque execution');
    DBMS_OUTPUT.PUT_LINE('Seuil CALCULE, N > actualisation / (direct - vue) = '
        || TO_CHAR(m_refresh / (m_direct - m_vue), '9990.00') || ', soit '
        || (FLOOR(m_refresh / (m_direct - m_vue)) + 1) || ' consultations entre deux actualisations');
END;
/
WHENEVER SQLERROR CONTINUE
SET FEEDBACK ON
