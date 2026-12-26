/*
 * c1_c2_etat.sql - calcule une empreinte de l'etat de la base dans la variable
 * SQL*Plus dont le nom est passe en parametre. Usage :
 *   VARIABLE etat_avant VARCHAR2(400)
 *   @@c1_c2_etat.sql etat_avant
 */
SET DEFINE ON
SET VERIFY OFF
BEGIN
    SELECT 'CLIENT_SOURCE=' || (SELECT COUNT(*) FROM CLIENT_SOURCE)
        || ' PERSONNE='     || (SELECT COUNT(*) FROM PERSONNE)
        || ' PANIER='       || (SELECT COUNT(*) || '/' || SUM(ORA_HASH(
                                   id_panier || '|' || id_site || '|' || capacite || '|'
                                   || prix_unitaire || '|' || TO_CHAR(debut, 'YYYYMMDDHH24MISS')))
                                  FROM PANIER)
        || ' GROUPE='       || (SELECT COUNT(*) || '/' || SUM(id_groupe) FROM GROUPE)
        || ' COMMANDE='     || (SELECT COUNT(*) || '/' || SUM(ORA_HASH(
                                   id_commande || '|' || id_client_source || '|' || id_panier || '|'
                                   || id_groupe || '|' || nb_places || '|' || montant || '|' || statut
                                   || '|' || TO_CHAR(date_commande, 'YYYYMMDDHH24MISS')))
                                  FROM COMMANDE)
        || ' AUDIT='        || (SELECT COUNT(*) || '/' || NVL(SUM(id_audit), 0) FROM AUDIT_COMMANDE)
        || ' REGISTRE='     || (SELECT COUNT(*) FROM USER_TABLES
                                 WHERE table_name = 'ESSAI_C1C2_GROUPE')
        || ' TRIGGERS='     || (SELECT COUNT(*) FROM USER_TRIGGERS
                                 WHERE status = 'ENABLED'
                                   AND trigger_name IN ('TRG_CMD_R08', 'TRG_CMD_CAPACITE',
                                                        'TRG_PANIER_GARDE', 'TRG_CMD_AUDIT'))
      INTO :&1
      FROM DUAL;
END;
/
