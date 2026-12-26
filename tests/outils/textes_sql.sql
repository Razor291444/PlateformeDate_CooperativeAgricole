-- textes_sql.sql - ADMINISTRATEUR : textes SQL gardes par Oracle, en memoire et
-- dans l'audit de la derniere heure. La sortie n'est ni affichee ni enregistree :
-- comptes.sh y cherche les secrets.
SET LONG 1000000 LONGCHUNKSIZE 32767 LINESIZE 32767 PAGESIZE 0 FEEDBACK OFF TRIMOUT ON
SELECT sql_fulltext FROM V$SQL;
VARIABLE audit REFCURSOR
BEGIN
    IF DBMS_DB_VERSION.VERSION >= 12 THEN
        OPEN :audit FOR 'SELECT sql_text FROM UNIFIED_AUDIT_TRAIL WHERE event_timestamp > SYSTIMESTAMP - INTERVAL ''1'' HOUR';
    ELSE
        OPEN :audit FOR 'SELECT sqltext FROM SYS.AUD$ WHERE ntimestamp# > SYS_EXTRACT_UTC(SYSTIMESTAMP) - INTERVAL ''1'' HOUR';
    END IF;
END;
/
PRINT audit
EXIT
