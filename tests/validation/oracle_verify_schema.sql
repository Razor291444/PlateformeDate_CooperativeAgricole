SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*)
      INTO v_count
      FROM USER_TABLES
     WHERE table_name IN (
         'SITE',
         'PERSONNE',
         'CLIENT_SOURCE',
         'PANIER',
         'GROUPE',
         'COMMANDE'
     );

    IF v_count <> 6 THEN
        RAISE_APPLICATION_ERROR(-20990, 'Attendu : 6 tables du schema');
    END IF;

    SELECT COUNT(*)
      INTO v_count
      FROM USER_CONSTRAINTS
     WHERE status = 'ENABLED'
       AND constraint_name IN (
           'PK_SITE', 'NN_SITE_NOM', 'NN_SITE_VILLE', 'NN_SITE_ROLE',
           'CK_SITE_ROLE',
           'PK_PERSONNE', 'UQ_PERS_EMAIL_NORM', 'CK_PERS_EMAIL_NORM',
           'CK_PERS_PARRAIN_DIFF', 'FK_PERS_PARRAIN',
           'PK_CLIENT_SOURCE', 'NN_CS_SITE', 'NN_CS_PERSONNE',
           'FK_CS_SITE', 'FK_CS_PERSONNE',
           'PK_PANIER', 'NN_PANIER_SITE', 'NN_PANIER_LIBELLE',
           'NN_PANIER_CATEGORIE', 'NN_PANIER_DEBUT', 'NN_PANIER_DUREE',
           'NN_PANIER_CAPACITE', 'NN_PANIER_PRIX', 'FK_PANIER_SITE',
           'CK_PANIER_DUREE_POS', 'CK_PANIER_CAPACITE_POS',
           'PK_GROUPE',
           'PK_COMMANDE', 'NN_CMD_CLIENT', 'NN_CMD_PANIER', 'NN_CMD_DATE',
           'NN_CMD_QTY', 'NN_CMD_MONTANT', 'NN_CMD_STATUT',
           'FK_CMD_CLIENT', 'FK_CMD_PANIER', 'FK_CMD_GROUPE',
           'CK_CMD_QTY_POS', 'CK_CMD_AMOUNT_NONNEG', 'CK_CMD_STATUS'
       );

    IF v_count <> 40 THEN
        RAISE_APPLICATION_ERROR(
            -20991,
            'Attendu : 40 contraintes nommees et actives'
        );
    END IF;

    SELECT COUNT(*)
      INTO v_count
      FROM USER_TRIGGERS
     WHERE status = 'ENABLED'
       AND trigger_name IN (
           'TRG_CMD_R08',
           'TRG_CMD_CAPACITE',
           'TRG_PANIER_GARDE'
       );

    IF v_count <> 3 THEN
        RAISE_APPLICATION_ERROR(
            -20992,
            'Attendu : 3 triggers actifs pour les regles interlignes'
        );
    END IF;

    SELECT COUNT(*)
      INTO v_count
      FROM USER_ERRORS
     WHERE name IN (
         'TRG_CMD_R08',
         'TRG_CMD_CAPACITE',
         'TRG_PANIER_GARDE'
     );

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20993, 'Erreur de compilation d''un trigger');
    END IF;

    SELECT
        (SELECT COUNT(*) FROM SITE)
        + (SELECT COUNT(*) FROM PERSONNE)
        + (SELECT COUNT(*) FROM CLIENT_SOURCE)
        + (SELECT COUNT(*) FROM PANIER)
        + (SELECT COUNT(*) FROM GROUPE)
        + (SELECT COUNT(*) FROM COMMANDE)
      INTO v_count
      FROM DUAL;

    IF v_count <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20994,
            'Le schema doit etre vide apres la creation'
        );
    END IF;

    DBMS_OUTPUT.PUT_LINE(
        'ACCEPTE: 6 tables, 40 contraintes nommees et 3 triggers valides; 0 ligne.'
    );
END;
/
