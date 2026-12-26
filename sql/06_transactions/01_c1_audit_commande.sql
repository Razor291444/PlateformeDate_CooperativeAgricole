/*
 * 01_c1_audit_commande.sql - C1 : journal d'audit de COMMANDE.
 *
 * Transaction : le trigger ecrit dans la transaction de l'operation tracee,
 * sans COMMIT ni transaction autonome. COMMIT conserve la commande et sa trace ;
 * ROLLBACK annule les deux. Une operation refusee ne laisse donc pas de trace.
 *
 * Donnees personnelles : ni nom, ni courriel, ni telephone ; seul
 * l'identifiant technique du client source est conserve.
 */
PROMPT === C1 : table, sequence et trigger d'audit ===

DECLARE
    PROCEDURE creer_si_absent(p_nom IN VARCHAR2, p_ddl IN VARCHAR2) IS
        v_nb NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_nb FROM USER_OBJECTS WHERE object_name = p_nom;
        IF v_nb = 0 THEN
            EXECUTE IMMEDIATE p_ddl;
            DBMS_OUTPUT.PUT_LINE('Cree : ' || p_nom);
        ELSE
            DBMS_OUTPUT.PUT_LINE('Conserve : ' || p_nom);
        END IF;
    END;
BEGIN
    -- Pas de cle etrangere vers COMMANDE : la trace survit a la suppression.
    creer_si_absent('AUDIT_COMMANDE', q'[
        CREATE TABLE AUDIT_COMMANDE (
            id_audit              NUMBER(19,0)
                CONSTRAINT PK_AUDIT_COMMANDE PRIMARY KEY,
            operation             VARCHAR2(6 CHAR)
                CONSTRAINT NN_AUD_OPERATION NOT NULL,
            horodatage            TIMESTAMP WITH TIME ZONE
                CONSTRAINT NN_AUD_HORODATAGE NOT NULL,
            utilisateur_bd        VARCHAR2(128 CHAR)
                CONSTRAINT NN_AUD_UTILISATEUR NOT NULL,
            utilisateur_appli     VARCHAR2(64 CHAR),
            id_commande           NUMBER(19,0)
                CONSTRAINT NN_AUD_COMMANDE NOT NULL,
            ancien_statut         VARCHAR2(20 CHAR),
            nouveau_statut        VARCHAR2(20 CHAR),
            ancien_nb_places      NUMBER,
            nouveau_nb_places     NUMBER,
            ancien_montant        NUMBER(12,2),
            nouveau_montant       NUMBER(12,2),
            ancien_id_panier      NUMBER(19,0),
            nouvel_id_panier      NUMBER(19,0),
            ancien_id_groupe      NUMBER(19,0),
            nouvel_id_groupe      NUMBER(19,0),
            ancien_id_client      NUMBER(19,0),
            nouvel_id_client      NUMBER(19,0),
            ancienne_date_cmd     TIMESTAMP,
            nouvelle_date_cmd     TIMESTAMP,
            CONSTRAINT CK_AUD_OPERATION
                CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE'))
        )]');
    creer_si_absent('IX_AUD_COMMANDE',
        'CREATE INDEX IX_AUD_COMMANDE ON AUDIT_COMMANDE (id_commande)');
    creer_si_absent('SEQ_AUDIT_COMMANDE', 'CREATE SEQUENCE SEQ_AUDIT_COMMANDE');
END;
/

CREATE OR REPLACE TRIGGER TRG_CMD_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON COMMANDE
FOR EACH ROW
DECLARE
    v_operation AUDIT_COMMANDE.operation%TYPE;
BEGIN
    v_operation := CASE
                       WHEN INSERTING THEN 'INSERT'
                       WHEN UPDATING  THEN 'UPDATE'
                       ELSE 'DELETE'
                   END;

    INSERT INTO AUDIT_COMMANDE (
        id_audit, operation, horodatage, utilisateur_bd, utilisateur_appli,
        id_commande,
        ancien_statut,     nouveau_statut,
        ancien_nb_places,  nouveau_nb_places,
        ancien_montant,    nouveau_montant,
        ancien_id_panier,  nouvel_id_panier,
        ancien_id_groupe,  nouvel_id_groupe,
        ancien_id_client,  nouvel_id_client,
        ancienne_date_cmd, nouvelle_date_cmd
    ) VALUES (
        SEQ_AUDIT_COMMANDE.NEXTVAL, v_operation, SYSTIMESTAMP,
        SYS_CONTEXT('USERENV', 'SESSION_USER'),
        SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'),
        NVL(:OLD.id_commande, :NEW.id_commande),
        :OLD.statut,           :NEW.statut,
        :OLD.nb_places,        :NEW.nb_places,
        :OLD.montant,          :NEW.montant,
        :OLD.id_panier,        :NEW.id_panier,
        :OLD.id_groupe,        :NEW.id_groupe,
        :OLD.id_client_source, :NEW.id_client_source,
        :OLD.date_commande,    :NEW.date_commande
    );
END;
/
SHOW ERRORS TRIGGER TRG_CMD_AUDIT
