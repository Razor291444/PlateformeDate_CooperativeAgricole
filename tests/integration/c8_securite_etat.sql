-- c8_securite_etat.sql - ADMINISTRATEUR, lecture seule : roles et comptes du projet
-- (numero interne, dates, droits, temoin du mot de passe) et etapes non reussies.
-- Le temoin est un hachage court du verificateur deja hache et sale par Oracle.
SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED FEEDBACK OFF LINESIZE 230 TAB OFF
WHENEVER SQLERROR EXIT FAILURE
DECLARE
    v_droits VARCHAR2(4000);
    v_etapes VARCHAR2(400);
    v_nb     PLS_INTEGER := 0;
BEGIN
    FOR u IN (SELECT s.name, s.user#, s.type#, TO_CHAR(s.ctime, 'HH24:MI:SS') AS cree, TO_CHAR(s.ptime, 'HH24:MI:SS') AS mdp,
                     ORA_HASH(s.spare4) AS temoin, d.account_status
                FROM SYS.USER$ s LEFT JOIN DBA_USERS d ON d.username = s.name
               WHERE s.name LIKE 'ROLE\_COOP\_%' ESCAPE '\' OR s.name LIKE 'AGENT\_%' ESCAPE '\'
                  OR s.name IN ('ANALYSTE_COOP', 'OPERATEUR_COOP', 'AUDITEUR_COOP') ORDER BY s.user#) LOOP
        SELECT LISTAGG(droit, ', ') WITHIN GROUP (ORDER BY droit) INTO v_droits
          FROM (SELECT privilege AS droit FROM DBA_SYS_PRIVS WHERE grantee = u.name
                UNION ALL SELECT granted_role FROM DBA_ROLE_PRIVS WHERE grantee = u.name
                UNION ALL SELECT privilege || ' ' || table_name FROM DBA_TAB_PRIVS WHERE grantee = u.name);
        v_nb := v_nb + 1;
        DBMS_OUTPUT.PUT_LINE('  ' || CASE u.type# WHEN 0 THEN 'role   ' ELSE 'compte ' END || RPAD(u.name, 21) || ' no ' || u.user#
            || ' cree ' || u.cree || CASE WHEN u.type# = 1 THEN ' ' || u.account_status || ' mdp ' || NVL(u.mdp, '-')
            || ' temoin ' || NVL(TO_CHAR(u.temoin), '-') END || ' droits [' || v_droits || ']');
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('  ' || v_nb || ' role(s) ou compte(s) du projet');
    FOR t IN (SELECT 1 FROM DBA_TABLES WHERE owner = 'COOP' AND table_name = 'ETAPE_INSTALLATION') LOOP
        EXECUTE IMMEDIATE 'SELECT MAX(CASE WHEN statut = ''OK'' THEN numero END) || '' ; non reussies : ''
            || NVL(LISTAGG(CASE WHEN statut <> ''OK'' THEN numero || '' '' || statut END, '', '') WITHIN GROUP (ORDER BY numero), ''aucune'')
            FROM COOP.ETAPE_INSTALLATION' INTO v_etapes;
        DBMS_OUTPUT.PUT_LINE('  derniere etape OK : ' || v_etapes);
    END LOOP;
END;
/
EXIT
