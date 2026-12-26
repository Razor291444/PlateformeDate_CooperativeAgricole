-- APRES : package C2 et trigger C3 actifs. A valide, B doit etre refusee.
EXEC C4_OUTILS.IDENTITE('B')
ALTER SESSION SET ISOLATION_LEVEL = READ COMMITTED;
-- Operation anterieure de B, dans la meme transaction
UPDATE CLIENT_SOURCE SET ville_source = 'Laval' WHERE id_client_source = 2;
EXEC C4_OUTILS.ATTENDRE('A_RESERVE')
-- 2. B demande la meme place : le package attend le verrou de A
SELECT * FROM C4_PLACES ORDER BY 1;
EXEC C4_OUTILS.CHRONO_DEBUT
WHENEVER SQLERROR CONTINUE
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
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
EXEC C4_OUTILS.CHRONO_FIN
-- 5. Rien du groupe refuse ; l'operation anterieure de B est preservee
SELECT (SELECT COUNT(*) FROM COMMANDE WHERE id_client_source = 2) AS commandes_b,
       (SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE utilisateur_appli = 'C4_B') AS traces_b,
       (SELECT ville_source FROM CLIENT_SOURCE WHERE id_client_source = 2) AS ville
  FROM DUAL;
ROLLBACK;
EXEC C4_OUTILS.SIGNALER('B_FIN')
