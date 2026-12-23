-- TRIGGER : meme variante SANS verrou ni relecture, mais triggers actifs.
EXEC C4_OUTILS.IDENTITE('A')
ALTER SESSION SET ISOLATION_LEVEL = READ COMMITTED;
SELECT trigger_name, status FROM USER_TRIGGERS WHERE trigger_name LIKE 'TRG_CMD%' ORDER BY 1;
-- 1. A lit les places restantes
SELECT * FROM C4_PLACES WHERE id_panier = 101;
EXEC :lues := C4_SANS_PROTECTION.LIRE(101)
EXEC C4_OUTILS.SIGNALER('A_LU')
EXEC C4_OUTILS.ATTENDRE('B_LU')
-- 3. A reserve : les triggers verrouillent le panier
EXEC C4_SANS_PROTECTION.RESERVER('A', 1, 101, :lues)
EXEC C4_OUTILS.SIGNALER('A_RESERVE')
EXEC C4_OUTILS.OBSERVER_ATTENTE('B')
EXEC C4_OUTILS.PAUSE(&pause)
-- 5. A valide
COMMIT;
EXEC C4_OUTILS.ATTENDRE('B_FIN')
-- 7. Etat final : une seule reservation, capacite respectee
SELECT * FROM C4_RESERVATIONS ORDER BY 1;
SELECT * FROM C4_PLACES WHERE id_panier = 101;
