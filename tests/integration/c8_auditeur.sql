-- c8_auditeur.sql - AUDITEUR_COOP : le journal nomme le compte reel.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    identite;
    lit('traces, sans celles des groupes refuses ou annules', 'SELECT LISTAGG(utilisateur_bd || '' '' || operation || '' '' || nouveau_nb_places, '', '')
          WITHIN GROUP (ORDER BY id_audit) FROM COOP.V_AUDIT_COMMANDE',
        'OPERATEUR_COOP INSERT 1, OPERATEUR_COOP INSERT 2, OPERATEUR_COOP INSERT 1');
    refus('modifier le journal', 'DELETE FROM COOP.V_AUDIT_COMMANDE', -41900);
    refus('table COMMANDE', 'SELECT COUNT(*) FROM COOP.COMMANDE', -942);
    bilan;
END;
/
EXIT
