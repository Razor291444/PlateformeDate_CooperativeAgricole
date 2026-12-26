-- c8_operateur.sql - OPERATEUR_COOP, installation integree, C7 active.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    v_plein NUMBER;   -- avant l'inclusion : une variable ne peut pas suivre une procedure
@@c8_assertions.sql
BEGIN
    identite;
    lit('commandes de tous les sites', 'SELECT COUNT(*) || '' sur '' || COUNT(DISTINCT ville) || '' villes'' FROM COOP.V_COMMANDE_OPERATEUR',
        '369745 sur 3 villes');
    lit('paniers historiquement sur-reserves', 'SELECT COUNT(*) FROM COOP.V_PANIER_DISPO WHERE places_restantes < 0', '31');

    refus('groupe impossible : Angers possible, Le Mans 4 places pour 3', appel(1, 0, 4), -20107, 'panier 9000000000004');
    lit('rien ne subsiste du groupe refuse', essai('V_COMMANDE_OPERATEUR'), '-');
    EXECUTE IMMEDIATE 'SELECT MIN(id_panier) FROM COOP.V_PANIER_DISPO WHERE places_restantes < 0' INTO v_plein;
    refus('groupe avec un panier reel deja sur-reserve', appel(1, 0, 0, v_plein), -20107, 'panier ' || v_plein);
    lit('rien ne subsiste du groupe refuse', essai('V_COMMANDE_OPERATEUR'), '-');

    EXECUTE IMMEDIATE appel(2, 2, 1);
    lit('groupe reserve sur trois sites', essai('V_COMMANDE_OPERATEUR'), 'Angers 2 CONFIRMEE, Laval 2 CONFIRMEE, Le Mans 1 CONFIRMEE');
    ROLLBACK;
    lit('apres ROLLBACK', essai('V_COMMANDE_OPERATEUR'), '-');

    refus('ecriture directe', 'UPDATE COOP.COMMANDE SET statut = ''ANNULEE''', -942);
    refus('journal d''audit', 'SELECT COUNT(*) FROM COOP.V_AUDIT_COMMANDE', -942);

    EXECUTE IMMEDIATE appel(1, 2, 1);
    COMMIT;
    lit('groupe valide par COMMIT', essai('V_COMMANDE_OPERATEUR'), 'Angers 1 CONFIRMEE, Laval 2 CONFIRMEE, Le Mans 1 CONFIRMEE');
    bilan;
END;
/
EXIT
