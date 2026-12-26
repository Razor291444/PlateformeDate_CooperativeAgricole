/*
 * suivi.sql <CREER|DEBUT|OK|ECHEC|LIRE> <numero> <nom> - PROPRIETAIRE : etat des
 * etapes, garde dans la base. Permet de refuser une deuxieme installation et de
 * reprendre apres un echec.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 200 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
BEGIN
    IF '&1' = 'CREER' THEN
        EXECUTE IMMEDIATE 'CREATE TABLE ETAPE_INSTALLATION (
            numero NUMBER(3) CONSTRAINT PK_ETAPE_INSTALLATION PRIMARY KEY,
            nom    VARCHAR2(100 CHAR) CONSTRAINT NN_ETAPE_NOM NOT NULL,
            statut VARCHAR2(5 CHAR) CONSTRAINT CK_ETAPE_STATUT CHECK (statut IN (''DEBUT'', ''OK'', ''ECHEC'')),
            debut  TIMESTAMP, fin TIMESTAMP)';
    ELSIF '&1' = 'DEBUT' THEN
        EXECUTE IMMEDIATE 'MERGE INTO ETAPE_INSTALLATION e USING (SELECT :1 AS numero FROM DUAL) n ON (e.numero = n.numero)
            WHEN MATCHED THEN UPDATE SET statut = ''DEBUT'', debut = SYSTIMESTAMP, fin = NULL
            WHEN NOT MATCHED THEN INSERT (numero, nom, statut, debut) VALUES (:2, :3, ''DEBUT'', SYSTIMESTAMP)'
            USING TO_NUMBER('&2'), TO_NUMBER('&2'), '&3';
    ELSIF '&1' IN ('OK', 'ECHEC') THEN
        EXECUTE IMMEDIATE 'UPDATE ETAPE_INSTALLATION SET statut = :1, fin = SYSTIMESTAMP WHERE numero = :2'
            USING '&1', TO_NUMBER('&2');
    ELSE
        FOR t IN (SELECT 1 FROM USER_TABLES WHERE table_name = 'ETAPE_INSTALLATION') LOOP
            DECLARE
                c SYS_REFCURSOR; n NUMBER; s VARCHAR2(5);
            BEGIN
                OPEN c FOR 'SELECT numero, statut FROM ETAPE_INSTALLATION ORDER BY numero';
                LOOP
                    FETCH c INTO n, s; EXIT WHEN c%NOTFOUND;
                    DBMS_OUTPUT.PUT_LINE('etape=' || n || ' ' || s);
                END LOOP;
                CLOSE c;
                -- Avant les etapes L5 a L7, la verification finale portait le numero 21.
                EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ETAPE_INSTALLATION WHERE numero = 21 AND nom = ''Verification finale''' INTO n;
                IF n > 0 THEN DBMS_OUTPUT.PUT_LINE('etape=99 ANCIENNE VERSION'); END IF;
            END;
        END LOOP;
    END IF;
    COMMIT;
END;
/
EXIT
