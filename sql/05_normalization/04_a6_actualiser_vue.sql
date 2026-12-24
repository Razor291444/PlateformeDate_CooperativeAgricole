/*
 * 04_a6_actualiser_vue.sql  (Ahmed Moubarak LAHLYAL)
 * A6 / L3 : actualisation complete de MV_CA_SITE_MOIS, puis date et stockage.
 *
 * ATTENTION : DBMS_MVIEW.REFRESH valide la transaction en cours (COMMIT). Ne jamais
 * l'appeler au milieu d'une reservation.
 *
 * atomic_refresh TRUE (valeur par defaut, ecrite pour etre explicite) : suppression
 * et reinsertion dans une seule transaction. Les lecteurs gardent les anciens chiffres
 * pendant le calcul, et une erreur les laisse en place.
 */
SET LINESIZE 160 PAGESIZE 200 SERVEROUTPUT ON FORMAT WRAPPED TAB OFF
COLUMN objet FORMAT A32
COLUMN type FORMAT A12
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

SET TIMING ON
PROMPT
PROMPT === A6, actualisation complete ===
BEGIN
    DBMS_MVIEW.REFRESH(list => 'MV_CA_SITE_MOIS', method => 'C', atomic_refresh => TRUE);
END;
/
SET TIMING OFF

PROMPT
PROMPT === Derniere actualisation (heure du serveur) ===
SELECT mview_name AS objet, last_refresh_type AS type,
       TO_CHAR(last_refresh_end_time, 'YYYY-MM-DD HH24:MI:SS') AS fin, staleness
  FROM USER_MVIEWS
 WHERE mview_name = 'MV_CA_SITE_MOIS';

PROMPT
PROMPT === Stockage de la vue et de ses index ===
SELECT s.segment_name AS objet, s.segment_type AS type, s.bytes / 1024 AS ko
  FROM USER_SEGMENTS s
 WHERE s.segment_name = 'MV_CA_SITE_MOIS'
    OR s.segment_name IN (SELECT index_name FROM USER_INDEXES WHERE table_name = 'MV_CA_SITE_MOIS')
 ORDER BY s.segment_type DESC;

WHENEVER SQLERROR CONTINUE
