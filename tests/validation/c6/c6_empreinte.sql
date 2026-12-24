-- c6_empreinte.sql - COOP_C6 : contenu des tables, droits accordes, objets.
SET FEEDBACK OFF HEADING OFF PAGESIZE 0 LINESIZE 300 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
SELECT 'COMMANDE=' || (SELECT COUNT(*) || '/' || NVL(SUM(ORA_HASH(id_commande || '|' || id_client_source || '|'
              || id_panier || '|' || id_groupe || '|' || nb_places || '|' || montant || '|' || statut)), 0) FROM COMMANDE)
    || ' GROUPE='      || (SELECT COUNT(*) || '/' || NVL(SUM(id_groupe), 0) FROM GROUPE)
    || ' AUDIT='       || (SELECT COUNT(*) || '/' || NVL(SUM(ORA_HASH(id_audit || operation || utilisateur_bd || id_commande)), 0) FROM AUDIT_COMMANDE)
    || ' PANIER='      || (SELECT COUNT(*) || '/' || NVL(SUM(capacite), 0) FROM PANIER)
    || ' CLIENT='      || (SELECT COUNT(*) FROM CLIENT_SOURCE)
    || ' COMPTE_SITE=' || (SELECT COUNT(*) || '/' || NVL(SUM(id_site), 0) FROM COMPTE_SITE)
    || ' DROITS='      || (SELECT COUNT(*) FROM USER_TAB_PRIVS_MADE)
    || ' TRIGGERS='    || (SELECT COUNT(*) FROM USER_TRIGGERS WHERE status = 'ENABLED')
    || ' INVALIDES='   || (SELECT COUNT(*) FROM USER_OBJECTS WHERE status <> 'VALID' AND object_type <> 'MATERIALIZED VIEW')
  FROM DUAL;
EXIT
