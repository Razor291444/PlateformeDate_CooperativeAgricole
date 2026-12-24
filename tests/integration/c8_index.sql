-- c8_index.sql - PROPRIETAIRE : la somme lue par TRG_CMD_CAPACITE (C3) passe par
-- l'index d'Amine (L5), et le resultat est celui de la table sans index.
SET SERVEROUTPUT ON SIZE UNLIMITED VERIFY OFF FEEDBACK OFF LINESIZE 240 TAB OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
EXPLAIN PLAN SET STATEMENT_ID = 'C8_INDEX' FOR
SELECT NVL(SUM(nb_places), 0) FROM COMMANDE WHERE id_panier = 1000 AND statut = 'CONFIRMEE';
DECLARE
@@c8_assertions.sql
BEGIN
    lit('acces choisi par Oracle', 'SELECT MAX(operation || '' '' || options || '' '' || object_name) FROM PLAN_TABLE
        WHERE statement_id = ''C8_INDEX'' AND object_name IS NOT NULL', 'INDEX RANGE SCAN IX_CMD_PANIER_STATUT');
    lit('la table n''est pas ouverte', 'SELECT COUNT(*) FROM PLAN_TABLE WHERE statement_id = ''C8_INDEX'' AND operation LIKE ''TABLE%''', '0');
    lit('paniers dont la somme differe avec et sans index', 'SELECT COUNT(*) FROM (
        SELECT /*+ INDEX(c IX_CMD_PANIER_STATUT) */ id_panier, SUM(nb_places) FROM COMMANDE c WHERE statut = ''CONFIRMEE'' GROUP BY id_panier
        MINUS SELECT /*+ FULL(c) */ id_panier, SUM(nb_places) FROM COMMANDE c WHERE statut = ''CONFIRMEE'' GROUP BY id_panier)', '0');
    bilan;
END;
/
ROLLBACK;
EXIT
