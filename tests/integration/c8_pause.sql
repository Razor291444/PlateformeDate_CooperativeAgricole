/*
 * c8_pause.sql <POSER|OTER> <ERREUR|ROLE|COMPTE|AVANT|APRES> <etape> - ADMINISTRATEUR,
 * base d'essai seulement. Panne reproductible : un trigger temporaire arrete la
 * session a un instant precis, le temps que le test tue l'installeur.
 *   ROLE    un premier role existe, le deuxieme va etre cree
 *   ERREUR  meme instant, mais Oracle rend une erreur, sans pause
 *   COMPTE  le compte existe, verrouille, avant la saisie du mot de passe
 *   AVANT   l'etape n'est pas encore commencee
 *   APRES   l'etape a produit tous ses effets, son succes n'est pas enregistre
 * Le trigger echoue toujours apres la pause : rien ne peut continuer ensuite.
 */
SET SERVEROUTPUT ON VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET DDL_LOCK_TIMEOUT = 10;
DECLARE
    v_fin VARCHAR2(200) := ' DBMS_SESSION.SLEEP(90); RAISE_APPLICATION_ERROR(-20909, ''Pause de test C8''); ';
BEGIN
    IF '&1' = 'OTER' THEN
        FOR t IN (SELECT 1 FROM DBA_TRIGGERS WHERE owner = 'SYS' AND trigger_name = 'C8_PAUSE') LOOP
            EXECUTE IMMEDIATE 'DROP TRIGGER SYS.C8_PAUSE';
        END LOOP;
    ELSIF '&2' IN ('ROLE', 'ERREUR') THEN
        IF '&2' = 'ERREUR' THEN v_fin := REPLACE(v_fin, 'DBMS_SESSION.SLEEP(90);'); END IF;
        EXECUTE IMMEDIATE 'CREATE TRIGGER SYS.C8_PAUSE BEFORE CREATE ON DATABASE BEGIN
            IF ORA_DICT_OBJ_TYPE = ''ROLE'' AND ORA_DICT_OBJ_NAME <> ''ROLE_COOP_ANALYSTE'' THEN' || v_fin || 'END IF; END;';
    ELSIF '&2' = 'COMPTE' THEN
        EXECUTE IMMEDIATE 'CREATE TRIGGER SYS.C8_PAUSE BEFORE ALTER ON DATABASE BEGIN
            IF ORA_DICT_OBJ_TYPE = ''USER'' THEN' || v_fin || 'END IF; END;';
    ELSIF '&2' = 'AVANT' THEN
        EXECUTE IMMEDIATE 'CREATE TRIGGER SYS.C8_PAUSE BEFORE INSERT ON COOP.ETAPE_INSTALLATION FOR EACH ROW
            WHEN (NEW.numero = &3) BEGIN' || v_fin || 'END;';
    ELSIF '&2' = 'APRES' THEN
        EXECUTE IMMEDIATE 'CREATE TRIGGER SYS.C8_PAUSE BEFORE UPDATE ON COOP.ETAPE_INSTALLATION FOR EACH ROW
            WHEN (NEW.numero = &3 AND NEW.statut = ''OK'') BEGIN' || v_fin || 'END;';
    END IF;
END;
/
EXIT
