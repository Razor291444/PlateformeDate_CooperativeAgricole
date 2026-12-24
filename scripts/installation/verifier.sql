/*
 * verifier.sql <proprietaire> - ADMINISTRATEUR, lecture seule : etat de
 * l'installation integree. Complete 04_c6_verifier.sql et 12_c7_verifier.sql.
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
            DBMS_OUTPUT.PUT_LINE('OK    ' || RPAD(p_libelle, 52) || NVL(v, '-'));
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || RPAD(p_libelle, 52) || NVL(v, '-') || ' (attendu ' || p_attendu || ')');
        END IF;
    END;
BEGIN
    FOR v IN (SELECT banner FROM V$VERSION WHERE ROWNUM = 1) LOOP
        DBMS_OUTPUT.PUT_LINE('Compte ' || USER || ', schema controle &1, ' || v.banner);
    END LOOP;
    verifier('Objets invalides', '-', 'SELECT LISTAGG(object_name, '', '') WITHIN GROUP (ORDER BY object_name)
        FROM DBA_OBJECTS o WHERE owner = ''&1'' AND status <> ''VALID''
         AND NOT (object_type = ''MATERIALIZED VIEW'' AND EXISTS (SELECT 1 FROM DBA_MVIEWS m WHERE m.owner = o.owner
                  AND m.mview_name = o.object_name AND m.compile_state = ''NEEDS_COMPILE''))');
    verifier('Erreurs de compilation', '0', 'SELECT COUNT(*) FROM DBA_ERRORS WHERE owner = ''&1''');
    verifier('Contraintes inactives ou non validees', '0', 'SELECT COUNT(*) FROM DBA_CONSTRAINTS WHERE owner = ''&1''
        AND (status <> ''ENABLED'' OR validated <> ''VALIDATED'') AND constraint_name NOT LIKE ''BIN$%''
        AND constraint_type IN (''P'', ''U'', ''R'', ''C'')');
    verifier('Triggers actifs', 'TRG_CMD_AUDIT, TRG_CMD_CAPACITE, TRG_CMD_R08, TRG_PANIER_GARDE',
        'SELECT LISTAGG(trigger_name, '', '') WITHIN GROUP (ORDER BY trigger_name) FROM DBA_TRIGGERS
          WHERE owner = ''&1'' AND status = ''ENABLED''');
    verifier('Triggers inactifs', '0', 'SELECT COUNT(*) FROM DBA_TRIGGERS WHERE owner = ''&1'' AND status <> ''ENABLED''');
    verifier('TRG_CMD_CAPACITE en version C3', '1', 'SELECT COUNT(*) FROM DBA_SOURCE WHERE owner = ''&1''
        AND name = ''TRG_CMD_CAPACITE'' AND text LIKE ''%Regle C3 :%''');
    verifier('Vues C6 en lecture seule', '7', 'SELECT COUNT(*) FROM DBA_VIEWS WHERE owner = ''&1'' AND read_only = ''Y''');
    verifier('Sequences au-dela des identifiants charges', '2', 'SELECT COUNT(*) FROM DBA_SEQUENCES WHERE sequence_owner = ''&1''
        AND ((sequence_name = ''SEQ_GROUPE'' AND last_number > (SELECT MAX(id_groupe) FROM &1..GROUPE))
          OR (sequence_name = ''SEQ_COMMANDE'' AND last_number > (SELECT MAX(id_commande) FROM &1..COMMANDE)))');
    verifier('Comptes metier ouverts', 'AGENT_ANGERS, AGENT_LAVAL, AGENT_LE_MANS, ANALYSTE_COOP, AUDITEUR_COOP, OPERATEUR_COOP',
        'SELECT LISTAGG(username, '', '') WITHIN GROUP (ORDER BY username) FROM DBA_USERS WHERE account_status = ''OPEN''
          AND username IN (SELECT grantee FROM DBA_ROLE_PRIVS WHERE granted_role LIKE ''ROLE\_COOP\_%'' ESCAPE ''\'')');
    verifier('Sites autorises', 'AGENT_ANGERS=2 AGENT_LAVAL=3 AGENT_LE_MANS=4 ANALYSTE_COOP=1234 OPERATEUR_COOP=1234',
        'SELECT LISTAGG(compte || ''='' || sites, '' '') WITHIN GROUP (ORDER BY compte) FROM (SELECT compte,
          LISTAGG(id_site) WITHIN GROUP (ORDER BY id_site) AS sites FROM &1..COMPTE_SITE GROUP BY compte)');
    verifier('Restes de tests : tables et triggers', '0', 'SELECT COUNT(*) FROM DBA_OBJECTS WHERE owner = ''&1''
        AND (object_name LIKE ''ESSAI\_%'' ESCAPE ''\'' OR object_name LIKE ''C_\_INSCRIRE%'' ESCAPE ''\'')');
    verifier('Restes de tests : comptes et roles', '0', 'SELECT COUNT(*) FROM SYS.USER$ WHERE REGEXP_LIKE(name, ''^(COOP_C|C|ROLE_C)[4-8](_|$)'')');
    verifier('Restes de tests : clients et paniers d''essai', '0', 'SELECT (SELECT COUNT(*) FROM &1..CLIENT_SOURCE WHERE nom_source LIKE ''TEST\_C1C2%'' ESCAPE ''\'')
        + (SELECT COUNT(*) FROM &1..PANIER WHERE libelle LIKE ''TEST\_C1C2%'' ESCAPE ''\'') FROM DUAL');
    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20907, v_ecarts || ' ecart(s) sur ' || v_controles || ' controles d''installation');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Installation : les ' || v_controles || ' controles sont passes.');
END;
/
EXIT
