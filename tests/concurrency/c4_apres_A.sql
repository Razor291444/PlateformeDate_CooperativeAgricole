-- APRES : package C2 et trigger C3 actifs. A valide, B doit etre refusee.
EXEC C4_OUTILS.IDENTITE('A')
ALTER SESSION SET ISOLATION_LEVEL = READ COMMITTED;
SELECT * FROM C4_PLACES ORDER BY 1;
-- 1. A reserve la derniere place d'Angers et une place a Laval (package C2)
DECLARE
  l PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
  l.EXTEND(2);
  l(1).id_client_source := 1; l(1).id_panier := 101; l(1).nb_places := 1;
  l(2).id_client_source := 1; l(2).id_panier := 102; l(2).nb_places := 1;
  PKG_COMMANDE_GROUPEE.passer_commande(l, :groupe);
  INSERT INTO ESSAI_C4_GROUPE (id_groupe, role) VALUES (:groupe, 'A');
END;
/
EXEC C4_OUTILS.SIGNALER('A_RESERVE')
-- 3. A garde sa transaction ouverte et constate que B attend
EXEC C4_OUTILS.OBSERVER_ATTENTE('B')
EXEC C4_OUTILS.PAUSE(&pause)
EXEC C4_OUTILS.OBSERVER_ATTENTE('B')
-- 4. A valide : le verrou est libere
COMMIT;
EXEC C4_OUTILS.ATTENDRE('B_FIN')
-- 6. Etat final : une seule reservation, capacite respectee
SELECT * FROM C4_RESERVATIONS ORDER BY 1;
SELECT * FROM C4_PLACES ORDER BY 1;
