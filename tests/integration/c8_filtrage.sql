-- c8_filtrage.sql <commandes d'Angers> - AGENT_ANGERS avec le droit temporaire :
-- la base filtre les lignes et masque les coordonnees (C7), sur les vraies donnees.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    lit('table COMMANDE filtree par C7', 'SELECT COUNT(*) FROM COOP.COMMANDE', '&1');
    lit('coordonnees masquees par C7', 'SELECT COUNT(*) || '' clients, '' || COUNT(email_source) || '' courriel, ''
          || COUNT(telephone_source) || '' telephone'' FROM COOP.CLIENT_SOURCE', '20539 clients, 0 courriel, 0 telephone');
    bilan;
END;
/
EXIT
