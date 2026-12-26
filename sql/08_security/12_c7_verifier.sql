/*
 * 12_c7_verifier.sql <proprietaire>  (Ahmed Moubarak LAHLYAL - membre C)
 * C7 : controle que les politiques reelles sont celles attendues. A lancer par un
 * ADMINISTRATEUR ; lecture seule. Echoue si une politique manque, est inactive,
 * differente ou en trop.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SET VERIFY OFF FEEDBACK OFF LINESIZE 160 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    TYPE t_politiques IS TABLE OF VARCHAR2(200) INDEX BY VARCHAR2(60);
    v_attendues t_politiques;
    v_cle       VARCHAR2(60);
    v_reel      VARCHAR2(200);
    v_colonnes  VARCHAR2(200);
    v_ecarts    PLS_INTEGER := 0;
    v_nb        PLS_INTEGER := 0;
    v_texte     VARCHAR2(400);
    v_nb_sites  NUMBER;
BEGIN
    SELECT MAX(banner) INTO v_texte FROM V$VERSION WHERE ROWNUM = 1;
    DBMS_OUTPUT.PUT_LINE('Compte ' || SYS_CONTEXT('USERENV', 'SESSION_USER') || ', schema controle &1');
    DBMS_OUTPUT.PUT_LINE(v_texte);
    SELECT MAX(value) INTO v_texte FROM V$OPTION WHERE parameter = 'Fine-grained access control';
    DBMS_OUTPUT.PUT_LINE('Option "Fine-grained access control" : ' || v_texte);

    -- fonction | SELECT INSERT UPDATE DELETE | controle a l'ecriture | active | colonnes masquees
    v_attendues('COMMANDE.C7_COMMANDE_SITE')         := 'COMMANDES_DU_SITE | YES YES YES YES | YES | YES | -';
    v_attendues('PANIER.C7_PANIER_SITE')             := 'PANIERS_DU_SITE | NO YES YES YES | YES | YES | -';
    v_attendues('CLIENT_SOURCE.C7_CLIENT_CONTACT')   := 'CONTACTS_MASQUES | YES NO NO NO | NO | YES | EMAIL_SOURCE,TELEPHONE_SOURCE';
    v_attendues('PERSONNE.C7_PERSONNE_CONTACT')      := 'CONTACTS_MASQUES | YES NO NO NO | NO | YES | COURRIEL_NORMALISE';

    DBMS_OUTPUT.PUT_LINE('=== Politiques : fonction | SELECT INSERT UPDATE DELETE | controle ecriture | active | colonnes ===');
    FOR p IN (SELECT object_name, policy_name, pf_owner, package, function, sel, ins, upd, del, chk_option, enable
                FROM DBA_POLICIES WHERE object_owner = '&1' ORDER BY object_name, policy_name) LOOP
        SELECT NVL(LISTAGG(sec_rel_column, ',') WITHIN GROUP (ORDER BY sec_rel_column), '-') INTO v_colonnes
          FROM DBA_SEC_RELEVANT_COLS
         WHERE object_owner = '&1' AND object_name = p.object_name AND policy_name = p.policy_name;
        v_cle := p.object_name || '.' || p.policy_name;
        v_reel := p.function || ' | ' || p.sel || ' ' || p.ins || ' ' || p.upd || ' ' || p.del || ' | '
               || p.chk_option || ' | ' || p.enable || ' | ' || v_colonnes;
        v_nb := v_nb + 1;
        IF v_attendues.EXISTS(v_cle) AND v_attendues(v_cle) = v_reel
           AND p.pf_owner = '&1' AND p.package = 'PKG_C7_SECURITE' THEN
            DBMS_OUTPUT.PUT_LINE('OK    ' || RPAD(v_cle, 34) || v_reel);
        ELSE
            v_ecarts := v_ecarts + 1;
            DBMS_OUTPUT.PUT_LINE('ECART ' || RPAD(v_cle, 34) || v_reel);
        END IF;
        v_attendues.DELETE(v_cle);
    END LOOP;
    v_cle := v_attendues.FIRST;
    WHILE v_cle IS NOT NULL LOOP
        v_ecarts := v_ecarts + 1;
        DBMS_OUTPUT.PUT_LINE('ECART ' || RPAD(v_cle, 34) || 'manquante');
        v_cle := v_attendues.NEXT(v_cle);
    END LOOP;

    SELECT LISTAGG(object_type || ' ' || status, ', ') WITHIN GROUP (ORDER BY object_type) INTO v_texte
      FROM DBA_OBJECTS WHERE owner = '&1' AND object_name = 'PKG_C7_SECURITE';
    IF v_texte = 'PACKAGE VALID, PACKAGE BODY VALID' THEN
        DBMS_OUTPUT.PUT_LINE('OK    PKG_C7_SECURITE : ' || v_texte);
    ELSE
        v_ecarts := v_ecarts + 1;
        DBMS_OUTPUT.PUT_LINE('ECART PKG_C7_SECURITE : ' || NVL(v_texte, 'absent'));
    END IF;

    -- Comptes ayant un role sur ce schema, et nombre de sites autorises. Un compte
    -- a 0 site ne voit aucune commande : normal pour un auditeur, oubli sinon.
    FOR c IN (SELECT DISTINCT r.grantee, r.granted_role FROM DBA_ROLE_PRIVS r
                JOIN DBA_TAB_PRIVS t ON t.grantee = r.granted_role AND t.owner = '&1'
                JOIN DBA_USERS u ON u.username = r.grantee ORDER BY r.grantee) LOOP
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM &1..COMPTE_SITE WHERE compte = :1' INTO v_nb_sites USING c.grantee;
        DBMS_OUTPUT.PUT_LINE('INFO  ' || RPAD(c.grantee, 20) || RPAD(c.granted_role, 24) || v_nb_sites || ' site(s)');
    END LOOP;

    -- Limite connue : ces comptes et roles ne sont jamais filtres.
    SELECT LISTAGG(grantee, ', ') WITHIN GROUP (ORDER BY grantee) INTO v_texte
      FROM DBA_SYS_PRIVS WHERE privilege = 'EXEMPT ACCESS POLICY';
    DBMS_OUTPUT.PUT_LINE('INFO  Non filtres : proprietaire &1 ; EXEMPT ACCESS POLICY : ' || v_texte);

    IF v_ecarts > 0 THEN
        RAISE_APPLICATION_ERROR(-20913, 'ECHEC C7 politiques : ' || v_ecarts || ' ecart(s)');
    END IF;
    DBMS_OUTPUT.PUT_LINE('C7 politiques : ' || v_nb || ' actives, conformes, aucune en trop.');
END;
/
EXIT
