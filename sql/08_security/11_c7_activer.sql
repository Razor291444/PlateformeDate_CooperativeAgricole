/*
 * 11_c7_activer.sql <proprietaire>  (Ahmed Moubarak LAHLYAL - membre C)
 * C7 : attache les quatre politiques aux tables. A lancer par un ADMINISTRATEUR,
 * apres 10_c7_politiques.sql. Le proprietaire n'a besoin d'aucun droit nouveau.
 *
 * S'arrete sans rien changer si l'option est absente (Oracle 11g XE) ou si une
 * politique du meme nom existe deja.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    c_schema CONSTANT VARCHAR2(30) := DBMS_ASSERT.SCHEMA_NAME('&1');
    v_option VARCHAR2(64);
    v_nb     NUMBER;

    PROCEDURE activer(p_table VARCHAR2, p_nom VARCHAR2, p_fonction VARCHAR2, p_operations VARCHAR2,
                      p_colonnes VARCHAR2 DEFAULT NULL) IS
    BEGIN
        DBMS_RLS.ADD_POLICY(
            object_schema         => c_schema,
            object_name           => p_table,
            policy_name           => p_nom,
            function_schema       => c_schema,
            policy_function       => 'PKG_C7_SECURITE.' || p_fonction,
            statement_types       => p_operations,
            -- Une ligne ecrite doit rester dans le perimetre, sinon ORA-28115.
            update_check          => p_colonnes IS NULL,
            sec_relevant_cols     => p_colonnes,
            sec_relevant_cols_opt => CASE WHEN p_colonnes IS NOT NULL THEN DBMS_RLS.ALL_ROWS END);
        DBMS_OUTPUT.PUT_LINE('Activee : ' || p_nom || ' sur ' || p_table);
    END;
BEGIN
    SELECT MAX(value) INTO v_option FROM V$OPTION WHERE parameter = 'Fine-grained access control';
    IF NVL(v_option, 'FALSE') <> 'TRUE' THEN
        RAISE_APPLICATION_ERROR(-20910, 'Securite par ligne indisponible dans cette edition d''Oracle : rien n''est change');
    END IF;
    SELECT COUNT(*) INTO v_nb FROM DBA_OBJECTS
     WHERE owner = c_schema AND object_name = 'PKG_C7_SECURITE'
       AND object_type IN ('PACKAGE', 'PACKAGE BODY') AND status = 'VALID';
    IF v_nb <> 2 THEN
        RAISE_APPLICATION_ERROR(-20911, 'PKG_C7_SECURITE absent ou invalide : lancer 10_c7_politiques.sql');
    END IF;
    SELECT COUNT(*) INTO v_nb FROM DBA_POLICIES
     WHERE object_owner = c_schema
       AND policy_name IN ('C7_COMMANDE_SITE', 'C7_PANIER_SITE', 'C7_CLIENT_CONTACT', 'C7_PERSONNE_CONTACT');
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20912, v_nb || ' politique(s) de ce nom existent deja : rien n''est change');
    END IF;

    activer('COMMANDE',      'C7_COMMANDE_SITE',    'COMMANDES_DU_SITE', 'SELECT,INSERT,UPDATE,DELETE');
    activer('PANIER',        'C7_PANIER_SITE',      'PANIERS_DU_SITE',   'INSERT,UPDATE,DELETE');
    activer('CLIENT_SOURCE', 'C7_CLIENT_CONTACT',   'CONTACTS_MASQUES',  'SELECT', 'EMAIL_SOURCE,TELEPHONE_SOURCE');
    activer('PERSONNE',      'C7_PERSONNE_CONTACT', 'CONTACTS_MASQUES',  'SELECT', 'COURRIEL_NORMALISE');
END;
/
EXIT
