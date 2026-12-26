-- c7_4_operateur.sql <normal|sans_site> - C7_OPERATEUR, droits C6 seulement.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    IF '&1' = 'sans_site' THEN
        -- Oubli de COMPTE_SITE : la reservation echoue, elle ne depasse rien.
        lit('F operateur sans site : commandes visibles', 'SELECT COUNT(*) FROM COOP_C7.V_COMMANDE_OPERATEUR', '0');
        refus('F operateur sans site : package', appel(1, 0, 0), -20105, 'panier inexistant (9000000000002)');
        refus('F operateur sans site : demande au-dela de la capacite', appel(0, 5, 0), -20105, 'panier inexistant (9000000000003)');
    ELSE
        lit('B toutes les commandes', par_site('COOP_C7.V_COMMANDE_OPERATEUR'), 'Angers 1, Laval 2, Le Mans 1');
        refus('E Laval, 3 places pour 2 restantes', appel(1, 3, 0), -20107, 'capacite 5, deja confirmees 3');
        EXECUTE IMMEDIATE appel(1, 2, 1);
        lit('B package sur trois sites', par_site('COOP_C7.V_COMMANDE_OPERATEUR'), 'Angers 2, Laval 3, Le Mans 2');
        lit('B places restantes', 'SELECT LISTAGG(ville || '' '' || places_restantes, '', '') WITHIN GROUP (ORDER BY ville)
              FROM COOP_C7.V_PANIER_DISPO', 'Angers 7, Laval 0, Le Mans 1');
        refus('E Laval, une place de plus', appel(0, 1, 0), -20107, 'deja confirmees 5');
        refus('E ecriture directe', 'UPDATE COOP_C7.COMMANDE SET statut = ''ANNULEE''', -942);
    END IF;
    bilan('operateur &1');
END;
/
EXIT
