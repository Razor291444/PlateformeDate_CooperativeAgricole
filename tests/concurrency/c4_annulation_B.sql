-- ANNULATION : A annule sa transaction, B doit reussir.
EXEC C4_OUTILS.IDENTITE('B')
ALTER SESSION SET ISOLATION_LEVEL = READ COMMITTED;
-- Operation anterieure de B, dans la meme transaction
UPDATE CLIENT_SOURCE SET ville_source = 'Laval' WHERE id_client_source = 2;
EXEC C4_OUTILS.ATTENDRE('A_RESERVE')
-- 2. B demande la meme place : le package attend le verrou de A
SELECT * FROM C4_PLACES ORDER BY 1;
EXEC C4_OUTILS.CHRONO_DEBUT
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 2; l(1).id_panier := 101; l(1).nb_places := 1;
  l(2).id_client_source := 2; l(2).id_panier := 102; l(2).nb_places := 1;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
  INSERT INTO ESSAI_C4_GROUPE (id_groupe, role) VALUES (:groupe, 'B');
END;
/
EXEC C4_OUTILS.CHRONO_FIN
-- 5. B a obtenu la place et valide
COMMIT;
EXEC C4_OUTILS.SIGNALER('B_FIN')
SELECT * FROM C4_RESERVATIONS ORDER BY 1;
SELECT operation, id_commande, utilisateur_appli AS acteur FROM AUDIT_COMMANDE ORDER BY id_audit;
