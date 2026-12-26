-- c7_6_panne.sql - C7_AGENT_ANGERS, fonction de securite supprimee : la table doit
-- devenir inaccessible, pas ouverte.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    refus('F fonction absente : table COMMANDE', 'SELECT COUNT(*) FROM COOP_C7.COMMANDE', -28110);
    refus('F fonction absente : vue C6', 'SELECT COUNT(*) FROM COOP_C7.V_COMMANDE_SITE', -28110);
    bilan('fonction absente');
END;
/
EXIT
