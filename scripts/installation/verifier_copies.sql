/*
 * verifier_copies.sql <proprietaire> - ADMINISTRATEUR, lecture seule.
 * Objets L5 et L6 qui contiennent une COPIE des donnees : C7 (securite par ligne) ne
 * filtre que COMMANDE, PANIER, CLIENT_SOURCE et PERSONNE du schema central. Ce controle
 * verifie donc que personne d'autre n'a de droit sur ces copies.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_ecarts    PLS_INTEGER := 0;
    v_controles PLS_INTEGER := 0;
    PROCEDURE verifier(p_libelle VARCHAR2, p_attendu VARCHAR2, p_requete VARCHAR2) IS
        v VARCHAR2(4000);
    BEGIN
        EXECUTE IMMEDIATE p_requete INTO v;
        v_controles := v_controles + 1;
        IF NVL(v, '-') = p_attendu THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || RPAD(p_libelle, 58) || NVL(v, '-'));
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || RPAD(p_libelle, 58) || NVL(v, '-') || ' (attendu ' || p_attendu || ')');
        END IF;
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== Copies de donnees : index, vue materialisee, fragments ===');
    verifier('Index du controle de capacite, colonnes', 'ID_PANIER, STATUT, NB_PLACES', 'SELECT LISTAGG(c.column_name, '', '') WITHIN GROUP (ORDER BY c.column_position)
        FROM DBA_INDEXES i JOIN DBA_IND_COLUMNS c ON c.index_owner = i.owner AND c.index_name = i.index_name
       WHERE i.owner = ''&1'' AND i.index_name = ''IX_CMD_PANIER_STATUT'' AND i.status = ''VALID''');
    verifier('Vue materialisee, mode d''actualisation', 'COMPLETE DEMAND', 'SELECT MAX(refresh_method || '' '' || refresh_mode) FROM DBA_MVIEWS
       WHERE owner = ''&1'' AND mview_name = ''MV_CA_SITE_MOIS''');
    verifier('Comptes de site ouverts', 'SITE_ANGERS, SITE_LAVAL, SITE_LEMANS', 'SELECT LISTAGG(username, '', '') WITHIN GROUP (ORDER BY username)
        FROM DBA_USERS WHERE username LIKE ''SITE\_%'' ESCAPE ''\'' AND account_status = ''OPEN''');
    verifier('Leurs privileges, en tout', 'CREATE SESSION=3 CREATE TABLE=3', 'SELECT LISTAGG(privilege || ''='' || n, '' '') WITHIN GROUP (ORDER BY privilege)
        FROM (SELECT privilege, COUNT(*) AS n FROM DBA_SYS_PRIVS WHERE grantee LIKE ''SITE\_%'' ESCAPE ''\'' GROUP BY privilege)');
    verifier('Leurs roles et droits sur des objets', '0', 'SELECT (SELECT COUNT(*) FROM DBA_ROLE_PRIVS WHERE grantee LIKE ''SITE\_%'' ESCAPE ''\'')
        + (SELECT COUNT(*) FROM DBA_TAB_PRIVS WHERE grantee LIKE ''SITE\_%'' ESCAPE ''\'') FROM DUAL');
    verifier('Droits donnes sur les tables des sites', '0', 'SELECT COUNT(*) FROM DBA_TAB_PRIVS WHERE owner LIKE ''SITE\_%'' ESCAPE ''\''');
    verifier('Droits donnes sur la vue materialisee et la vue globale', '0', 'SELECT COUNT(*) FROM DBA_TAB_PRIVS
       WHERE owner = ''&1'' AND table_name IN (''MV_CA_SITE_MOIS'', ''V_COMMANDE_GLOBALE'')');
    verifier('Lecteurs de toutes les tables (SELECT/READ ANY TABLE)', '0', 'SELECT COUNT(*) FROM DBA_SYS_PRIVS p JOIN DBA_USERS u ON u.username = p.grantee
       WHERE p.privilege IN (''SELECT ANY TABLE'', ''READ ANY TABLE'') AND u.oracle_maintained = ''N''');
    verifier('Liens de base prives du proprietaire', 'L_ANGERS, L_LAVAL, L_LEMANS', 'SELECT LISTAGG(db_link, '', '') WITHIN GROUP (ORDER BY db_link)
        FROM DBA_DB_LINKS WHERE owner = ''&1''');
    verifier('Liens de base publics', '0', 'SELECT COUNT(*) FROM DBA_DB_LINKS WHERE owner = ''PUBLIC''');
    verifier('Tables par site (Angers, Laval, Le Mans)', '4 4 4', 'SELECT LISTAGG(n, '' '') WITHIN GROUP (ORDER BY owner) FROM (SELECT owner, COUNT(*) AS n
        FROM DBA_TABLES WHERE owner LIKE ''SITE\_%'' ESCAPE ''\'' GROUP BY owner)');
    verifier('Contraintes de site inactives ou non validees', '0', 'SELECT COUNT(*) FROM DBA_CONSTRAINTS WHERE owner LIKE ''SITE\_%'' ESCAPE ''\''
        AND (status <> ''ENABLED'' OR validated <> ''VALIDATED'')');
    verifier('Cles primaires et etrangeres des sites', 'P=12 R=6', 'SELECT LISTAGG(constraint_type || ''='' || n, '' '') WITHIN GROUP (ORDER BY constraint_type)
        FROM (SELECT constraint_type, COUNT(*) AS n FROM DBA_CONSTRAINTS WHERE owner LIKE ''SITE\_%'' ESCAPE ''\'' AND constraint_type IN (''P'', ''R'') GROUP BY constraint_type)');

    DBMS_OUTPUT.PUT_LINE('=== Fragments compares aux tables centrales, dans les deux sens ===');
    verifier('Paniers : lignes, manquants, en trop', '22857 0 0', 'WITH f AS (SELECT * FROM SITE_ANGERS.PANIER UNION ALL SELECT * FROM SITE_LAVAL.PANIER UNION ALL SELECT * FROM SITE_LEMANS.PANIER)
        SELECT (SELECT COUNT(*) FROM f) || '' '' || (SELECT COUNT(*) FROM (SELECT * FROM &1..PANIER MINUS SELECT * FROM f))
            || '' '' || (SELECT COUNT(*) FROM (SELECT * FROM f MINUS SELECT * FROM &1..PANIER)) FROM DUAL');
    verifier('Fiches client completes : lignes, manquantes, en trop', '20537 0 0', 'WITH f AS (SELECT * FROM SITE_ANGERS.CLIENT_SOURCE UNION ALL SELECT * FROM SITE_LAVAL.CLIENT_SOURCE UNION ALL SELECT * FROM SITE_LEMANS.CLIENT_SOURCE)
        SELECT (SELECT COUNT(*) FROM f) || '' '' || (SELECT COUNT(*) FROM (SELECT * FROM &1..CLIENT_SOURCE MINUS SELECT * FROM f))
            || '' '' || (SELECT COUNT(*) FROM (SELECT * FROM f MINUS SELECT * FROM &1..CLIENT_SOURCE)) FROM DUAL');
    verifier('Copies reduites : lignes par site, lignes fausses', '20537 20537 20537 0', 'SELECT (SELECT COUNT(*) FROM SITE_ANGERS.CLIENT_REDUIT) || '' '' || (SELECT COUNT(*) FROM SITE_LAVAL.CLIENT_REDUIT)
            || '' '' || (SELECT COUNT(*) FROM SITE_LEMANS.CLIENT_REDUIT) || '' '' || (SELECT COUNT(*) FROM (
            (SELECT * FROM SITE_ANGERS.CLIENT_REDUIT UNION SELECT * FROM SITE_LAVAL.CLIENT_REDUIT UNION SELECT * FROM SITE_LEMANS.CLIENT_REDUIT)
            MINUS SELECT id_client_source, id_site_origine FROM &1..CLIENT_SOURCE)) FROM DUAL');
    verifier('Colonnes des copies reduites', 'ID_CLIENT_SOURCE, ID_SITE_ORIGINE', 'SELECT LISTAGG(DISTINCT column_name, '', '') WITHIN GROUP (ORDER BY column_name) FROM DBA_TAB_COLUMNS
       WHERE owner LIKE ''SITE\_%'' ESCAPE ''\'' AND table_name = ''CLIENT_REDUIT''');
    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20909, v_ecarts || ' ecart(s) sur ' || v_controles || ' controles des copies');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Copies : les ' || v_controles || ' controles sont passes.');
END;
/
EXIT
