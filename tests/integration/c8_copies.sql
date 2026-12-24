-- c8_copies.sql - PROPRIETAIRE, pendant executer_c8.sh metier : l'operateur vient de
-- valider un groupe de trois commandes sur trois sites. Il est dans la base centrale.
-- Les copies L5 et L6 (fragments, vue materialisee) ne le voient pas : ni les triggers
-- ni le package ne les mettent a jour, et la reservation ne depend pas d'elles.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
@@c8_assertions.sql
BEGIN
    lit('base centrale, COMMANDE', 'SELECT COUNT(*) FROM COMMANDE', '369748');
    lit('fragments, V_COMMANDE_GLOBALE', 'SELECT COUNT(*) FROM V_COMMANDE_GLOBALE', '369745');
    lit('commandes absentes des fragments, par site', 'SELECT LISTAGG(id_site, '', '') WITHIN GROUP (ORDER BY id_site) FROM (
        SELECT p.id_site, c.id_commande FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier
        MINUS SELECT id_site, id_commande FROM V_COMMANDE_GLOBALE)', '2, 3, 4');
    lit('commandes confirmees : base centrale, vue materialisee', 'SELECT (SELECT COUNT(*) FROM COMMANDE WHERE statut = ''CONFIRMEE'')
        || '', '' || (SELECT SUM(nb_commandes) FROM MV_CA_SITE_MOIS) FROM DUAL', '340717, 340714');
    COMMIT;     -- ferme la transaction ouverte par la lecture des liens
    bilan;
END;
/
EXIT
