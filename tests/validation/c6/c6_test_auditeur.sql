-- c6_test_auditeur.sql - connecte en C6_AUDITEUR.
@@c6_connexion.sql
DECLARE
@@c6_assertions.sql
BEGIN
    -- Le journal nomme le compte reel, meme si l'ecriture passe par le package.
    lit('I', 'V_AUDIT_COMMANDE, traces par compte', 'SELECT LISTAGG(utilisateur_bd || '' '' || nb, '', '')
          WITHIN GROUP (ORDER BY utilisateur_bd) FROM (SELECT utilisateur_bd, COUNT(*) AS nb
          FROM COOP_C6.V_AUDIT_COMMANDE GROUP BY utilisateur_bd)', 'C6_OPERATEUR 3, COOP_C6 3');
    objets_accessibles('V_AUDIT_COMMANDE');
    refus('I', 'DELETE FROM COOP_C6.V_AUDIT_COMMANDE', c_droit_absent);
    refus('I', 'UPDATE COOP_C6.V_AUDIT_COMMANDE SET utilisateur_bd = ''AUTRE''', c_droit_absent);
    refus('C', 'SELECT COUNT(*) FROM COOP_C6.V_CLIENT_OPERATEUR', -942);
    refus('G', appel_package(1, 1, 1), -6550, c_package);
    interdits;
    bilan;
END;
/
