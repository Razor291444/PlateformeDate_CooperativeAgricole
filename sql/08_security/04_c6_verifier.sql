/*
 * 04_c6_verifier.sql <proprietaire> <prefixe>  (Ahmed Moubarak LAHLYAL - membre C)
 * C6 : compare les droits REELS du dictionnaire Oracle a la matrice attendue.
 * A lancer par un ADMINISTRATEUR ; lecture seule. Echoue si un droit manque ou
 * est en trop, y compris un droit donne a PUBLIC ou directement a un compte.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SET VERIFY OFF FEEDBACK OFF LINESIZE 150 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    TYPE t_droits IS TABLE OF VARCHAR2(10) INDEX BY VARCHAR2(200);
    v_attendus t_droits;
    v_reels    t_droits;
    v_cle      VARCHAR2(200);
    v_ecarts   PLS_INTEGER := 0;
    v_nb       NUMBER;
    v_lecture  VARCHAR2(6) := CASE WHEN DBMS_DB_VERSION.VERSION >= 12 THEN 'READ' ELSE 'SELECT' END;

    FUNCTION cle(p_beneficiaire VARCHAR2, p_type VARCHAR2, p_droit VARCHAR2, p_objet VARCHAR2,
                 p_transmissible VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        RETURN RPAD(p_beneficiaire, 24) || ' ' || RPAD(p_type, 8) || ' ' || RPAD(p_droit, 15) || ' '
            || RPAD(NVL(p_objet, '-'), GREATEST(22, NVL(LENGTH(p_objet), 1))) || ' ' || p_transmissible;
    END;

    PROCEDURE attendre(p_role VARCHAR2, p_type VARCHAR2, p_droit VARCHAR2, p_objet VARCHAR2 DEFAULT NULL) IS
    BEGIN
        v_attendus(cle('&2._' || p_role, p_type, p_droit, p_objet, 'NO')) := 'attendu';
    END;
BEGIN
    -- Matrice attendue : docs/fiabilite/C6_droits_acces.md.
    attendre('ANALYSTE',   'SYSTEME', 'CREATE SESSION');
    attendre('ANALYSTE',   'OBJET',   v_lecture, 'V_STAT_VENTES');
    attendre('ANALYSTE',   'OBJET',   v_lecture, 'V_PANIER_DISPO');
    attendre('AGENT_SITE', 'SYSTEME', 'CREATE SESSION');
    attendre('AGENT_SITE', 'OBJET',   v_lecture, 'V_COMMANDE_SITE');
    attendre('AGENT_SITE', 'OBJET',   v_lecture, 'V_PANIER_SITE');
    attendre('OPERATEUR',  'SYSTEME', 'CREATE SESSION');
    attendre('OPERATEUR',  'OBJET',   v_lecture, 'V_PANIER_DISPO');
    attendre('OPERATEUR',  'OBJET',   v_lecture, 'V_CLIENT_OPERATEUR');
    attendre('OPERATEUR',  'OBJET',   v_lecture, 'V_COMMANDE_OPERATEUR');
    attendre('OPERATEUR',  'OBJET',   'EXECUTE', 'PKG_COMMANDE_GROUPEE');
    attendre('AUDITEUR',   'SYSTEME', 'CREATE SESSION');
    attendre('AUDITEUR',   'OBJET',   v_lecture, 'V_AUDIT_COMMANDE');

    FOR d IN (
        -- Tout droit sur un objet du schema, quel que soit son beneficiaire.
        SELECT grantee, 'OBJET' AS type, privilege, table_name AS objet, grantable AS transmissible
          FROM DBA_TAB_PRIVS WHERE owner = '&1'
        UNION
        SELECT grantee, 'COLONNE', privilege, table_name || '.' || column_name, grantable
          FROM DBA_COL_PRIVS WHERE owner = '&1'
        UNION
        SELECT grantee, 'AUTRE', privilege, owner || '.' || table_name, grantable
          FROM DBA_TAB_PRIVS WHERE owner <> '&1'
           AND grantee IN ('&2._ANALYSTE', '&2._AGENT_SITE', '&2._OPERATEUR', '&2._AUDITEUR')
        UNION
        SELECT grantee, 'SYSTEME', privilege, NULL, admin_option FROM DBA_SYS_PRIVS
         WHERE grantee IN ('&2._ANALYSTE', '&2._AGENT_SITE', '&2._OPERATEUR', '&2._AUDITEUR', 'PUBLIC')
        UNION
        SELECT grantee, 'ROLE', granted_role, NULL, admin_option FROM DBA_ROLE_PRIVS
         WHERE grantee IN ('&2._ANALYSTE', '&2._AGENT_SITE', '&2._OPERATEUR', '&2._AUDITEUR')
    ) LOOP
        v_reels(cle(d.grantee, d.type, d.privilege, d.objet, d.transmissible)) := 'reel';
    END LOOP;

    FOR v IN (SELECT banner FROM V$VERSION WHERE ROWNUM = 1) LOOP
        DBMS_OUTPUT.PUT_LINE('Compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ', schema controle &1');
        DBMS_OUTPUT.PUT_LINE(v.banner);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('=== Droits reels des roles, compares a la matrice ===');
    DBMS_OUTPUT.PUT_LINE('      ' || cle('BENEFICIAIRE', 'TYPE', 'PRIVILEGE', 'OBJET', 'TRANSMISSIBLE'));
    v_cle := v_reels.FIRST;
    WHILE v_cle IS NOT NULL LOOP
        IF v_attendus.EXISTS(v_cle) THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || v_cle);
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || v_cle || '  <- en trop');
        END IF;
        v_cle := v_reels.NEXT(v_cle);
    END LOOP;
    v_cle := v_attendus.FIRST;
    WHILE v_cle IS NOT NULL LOOP
        IF NOT v_reels.EXISTS(v_cle) THEN
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || v_cle || '  <- manquant');
        END IF;
        v_cle := v_attendus.NEXT(v_cle);
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('=== Comptes ayant un de ces roles ===');
    FOR c IN (SELECT DISTINCT grantee FROM DBA_ROLE_PRIVS
               WHERE granted_role IN ('&2._ANALYSTE', '&2._AGENT_SITE', '&2._OPERATEUR', '&2._AUDITEUR')
               ORDER BY grantee) LOOP
        -- Un seul role, non transmissible, et aucun droit direct.
        SELECT (SELECT COUNT(*) FROM DBA_ROLE_PRIVS WHERE grantee = c.grantee)
             + (SELECT COUNT(*) FROM DBA_ROLE_PRIVS WHERE grantee = c.grantee AND admin_option = 'YES')
             + (SELECT COUNT(*) FROM DBA_SYS_PRIVS  WHERE grantee = c.grantee)
             + (SELECT COUNT(*) FROM DBA_TAB_PRIVS  WHERE grantee = c.grantee)
             + (SELECT COUNT(*) FROM DBA_COL_PRIVS  WHERE grantee = c.grantee)
          INTO v_nb FROM DUAL;
        FOR r IN (SELECT granted_role FROM DBA_ROLE_PRIVS WHERE grantee = c.grantee) LOOP
            DBMS_OUTPUT.PUT_LINE(CASE WHEN v_nb = 1 THEN 'OK    ' ELSE 'ECART ' END
                || RPAD(c.grantee, 24) || ' ' || RPAD(r.granted_role, 24)
                || CASE WHEN v_nb = 1 THEN 'un seul role, aucun droit direct'
                        ELSE 'role multiple, transmissible ou droit direct' END);
        END LOOP;
        IF v_nb <> 1 THEN v_ecarts := v_ecarts + 1; END IF;
    END LOOP;

    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20952, 'ECHEC C6 matrice : ' || v_ecarts || ' ecart(s)');
    END IF;
    DBMS_OUTPUT.PUT_LINE('C6 matrice : ' || v_reels.COUNT || ' droits reels, '
        || v_attendus.COUNT || ' attendus, aucun ecart.');
END;
/
