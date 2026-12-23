/*
 * 03_c6_privileges.sql <prefixe>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : droits sur les objets. A lancer par le PROPRIETAIRE du schema, apres
 * 01 et 02. Peut etre relance.
 *
 * READ remplace SELECT depuis Oracle 12c : avec SELECT, un simple lecteur peut
 * poser un verrou par LOCK TABLE. Oracle 11g ne connait que SELECT.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_lecture VARCHAR2(6) := CASE WHEN DBMS_DB_VERSION.VERSION >= 12 THEN 'READ' ELSE 'SELECT' END;

    PROCEDURE accorder(p_droit VARCHAR2, p_objet VARCHAR2, p_role VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE 'GRANT ' || p_droit || ' ON ' || p_objet || ' TO &1._' || p_role;
        DBMS_OUTPUT.PUT_LINE(RPAD('&1._' || p_role, 24) || RPAD(p_droit, 9) || p_objet);
    END;
BEGIN
    accorder(v_lecture, 'V_STAT_VENTES',        'ANALYSTE');
    accorder(v_lecture, 'V_PANIER_DISPO',       'ANALYSTE');

    accorder(v_lecture, 'V_COMMANDE_SITE',      'AGENT_SITE');
    accorder(v_lecture, 'V_PANIER_SITE',        'AGENT_SITE');

    accorder(v_lecture, 'V_PANIER_DISPO',       'OPERATEUR');
    accorder(v_lecture, 'V_CLIENT_OPERATEUR',   'OPERATEUR');
    accorder(v_lecture, 'V_COMMANDE_OPERATEUR', 'OPERATEUR');
    -- Le package s'execute avec les droits du proprietaire : l'operateur n'a
    -- besoin d'aucun droit sur les tables ni sur les sequences.
    accorder('EXECUTE', 'PKG_COMMANDE_GROUPEE', 'OPERATEUR');

    accorder(v_lecture, 'V_AUDIT_COMMANDE',     'AUDITEUR');
END;
/
