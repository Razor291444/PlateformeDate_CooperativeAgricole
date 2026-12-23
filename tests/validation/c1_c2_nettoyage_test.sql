/*
 * c1_c2_nettoyage_test.sql - verifie que le nettoyage C1-C2 epargne des donnees
 * etrangeres dont les identifiants sont eleves, voisins ou identiques.
 * Les donnees "etrangeres" sont creees puis retirees ici, une par une. En cas
 * d'arret, executer c1_c2_nettoyage.sql puis le dernier bloc de retrait.
 */
SET SERVEROUTPUT ON
SET LINESIZE 180
SET TAB OFF
SET FEEDBACK OFF
SET TRIMSPOOL ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

VARIABLE etat_avant VARCHAR2(400)
VARIABLE etat_etranger VARCHAR2(400)
VARIABLE etat_apres VARCHAR2(400)
@@c1_c2_etat.sql etat_avant

PROMPT === N1. Donnees etrangeres a identifiants eleves, puis nettoyage ===
BEGIN
    INSERT INTO PERSONNE (id_personne, courriel_normalise)
    VALUES (9000000000500, 'etranger@example.test');
    INSERT INTO CLIENT_SOURCE (id_client_source, id_site_origine, id_personne, nom_source)
    VALUES (9000000000500, 2, 9000000000500, 'Client etranger');
    -- Identifiant voisin et libelle proche de ceux du jeu d'essai.
    INSERT INTO PANIER VALUES (9000000000005, 2, 'TEST_C1C2 Angers', 'mixte',
        TIMESTAMP '2030-06-01 10:00:00', 60, 10, 12.50);
    INSERT INTO GROUPE (id_groupe) VALUES (9000000000500);
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, id_groupe,
                          date_commande, nb_places, montant, statut)
    VALUES (9000000000500, 9000000000500, 9000000000005, 9000000000500,
            TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Cree : 1 personne, 1 client, 1 panier, 1 groupe, 1 commande et sa trace.');
END;
/
@@c1_c2_etat.sql etat_etranger
@@c1_c2_jeu_essai.sql
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_groupe NUMBER;
BEGIN
    v_lignes.EXTEND(2);
    v_lignes(1).id_client_source := 9000000000001;
    v_lignes(1).id_panier := 9000000000002; v_lignes(1).nb_places := 1;
    v_lignes(2).id_client_source := 9000000000002;
    v_lignes(2).id_panier := 9000000000003; v_lignes(2).nb_places := 1;
    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (v_groupe);
    -- Une commande d'essai rejoint aussi le groupe etranger, qui doit survivre.
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, id_groupe,
                          date_commande, nb_places, montant, statut)
    VALUES (9000000000101, 9000000000001, 9000000000004, 9000000000500,
            TIMESTAMP '2030-05-01 09:00:00', 1, 8, 'CONFIRMEE');
    COMMIT;
END;
/
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT (SELECT COUNT(*) FROM PERSONNE       WHERE id_personne = 9000000000500)
         + (SELECT COUNT(*) FROM CLIENT_SOURCE  WHERE id_client_source = 9000000000500)
         + (SELECT COUNT(*) FROM PANIER         WHERE id_panier = 9000000000005)
         + (SELECT COUNT(*) FROM GROUPE         WHERE id_groupe = 9000000000500)
         + (SELECT COUNT(*) FROM COMMANDE       WHERE id_commande = 9000000000500)
         + (SELECT COUNT(*) FROM AUDIT_COMMANDE WHERE id_commande = 9000000000500)
      INTO v_nb FROM DUAL;
    DBMS_OUTPUT.PUT_LINE('Lignes etrangeres encore presentes : ' || v_nb || '/6');
    IF v_nb <> 6 OR :etat_apres <> :etat_etranger THEN
        RAISE_APPLICATION_ERROR(-20978, 'ECHEC N1 : des donnees etrangeres ont ete touchees');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK N1 : jeu d''essai retire, donnees etrangeres intactes.');
END;
/

PROMPT
PROMPT === N2. Collision : un panier etranger porte un identifiant du jeu ===
INSERT INTO PANIER VALUES (9000000000002, 2, 'Panier etranger', 'mixte',
    TIMESTAMP '2030-06-01 10:00:00', 60, 10, 12.50);
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, id_groupe,
                      date_commande, nb_places, montant, statut)
VALUES (9000000000501, 9000000000500, 9000000000002, NULL,
        TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
COMMIT;
@@c1_c2_etat.sql etat_etranger
PROMPT Refus attendu (ORA-20977) :
WHENEVER SQLERROR CONTINUE
@@c1_c2_jeu_essai.sql
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
PROMPT Nettoyage lance malgre tout :
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
BEGIN
    IF :etat_apres <> :etat_etranger THEN
        RAISE_APPLICATION_ERROR(-20978, 'ECHEC N2 : la collision a modifie des donnees');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK N2 : jeu d''essai refuse, aucune donnee modifiee.');
END;
/

PROMPT
PROMPT === N3. Groupe etranger VIDE rejoint par une commande de test ===
DECLARE
    v_nb NUMBER;
BEGIN
    -- Le panier etranger de N2 libere l'identifiant du jeu d'essai.
    DELETE FROM COMMANDE       WHERE id_commande = 9000000000501;
    DELETE FROM AUDIT_COMMANDE WHERE id_commande = 9000000000501;
    DELETE FROM PANIER WHERE id_panier = 9000000000002 AND libelle = 'Panier etranger';
    INSERT INTO GROUPE (id_groupe) VALUES (9000000000503);
    COMMIT;
    SELECT COUNT(*) INTO v_nb FROM COMMANDE WHERE id_groupe = 9000000000503;
    DBMS_OUTPUT.PUT_LINE('Groupe etranger 9000000000503 cree avant le jeu d''essai, commandes : ' || v_nb);
END;
/
@@c1_c2_etat.sql etat_etranger
@@c1_c2_jeu_essai.sql
VARIABLE groupe_test NUMBER
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
BEGIN
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, id_groupe,
                          date_commande, nb_places, montant, statut)
    VALUES (9000000000101, 9000000000001, 9000000000004, 9000000000503,
            TIMESTAMP '2030-05-01 09:00:00', 1, 8, 'CONFIRMEE');
    v_lignes.EXTEND(1);
    v_lignes(1).id_client_source := 9000000000001;
    v_lignes(1).id_panier := 9000000000002; v_lignes(1).nb_places := 1;
    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, :groupe_test);
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (:groupe_test);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Commande de test rattachee au groupe etranger ; groupe '
        || :groupe_test || ' cree par le test.');
END;
/
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
DECLARE
    v_etranger NUMBER;
    v_test     NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_etranger FROM GROUPE WHERE id_groupe = 9000000000503;
    SELECT COUNT(*) INTO v_test     FROM GROUPE WHERE id_groupe = :groupe_test;
    DBMS_OUTPUT.PUT_LINE('Apres nettoyage : groupe etranger=' || v_etranger
        || ' groupe cree par le test=' || v_test);
    IF v_etranger <> 1 OR v_test <> 0 OR :etat_apres <> :etat_etranger THEN
        RAISE_APPLICATION_ERROR(-20978, 'ECHEC N3 : propriete des groupes non respectee');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK N3 : groupe etranger conserve, groupe du test retire.');
END;
/

PROMPT
PROMPT === Retrait des donnees creees par ce test et retour a l'etat initial ===
BEGIN
    DELETE FROM COMMANDE       WHERE id_commande IN (9000000000500, 9000000000501);
    DELETE FROM AUDIT_COMMANDE WHERE id_commande IN (9000000000500, 9000000000501);
    DELETE FROM GROUPE         WHERE id_groupe IN (9000000000500, 9000000000503);
    DELETE FROM PANIER         WHERE id_panier = 9000000000005 AND libelle = 'TEST_C1C2 Angers';
    DELETE FROM PANIER         WHERE id_panier = 9000000000002 AND libelle = 'Panier etranger';
    DELETE FROM CLIENT_SOURCE  WHERE id_client_source = 9000000000500;
    DELETE FROM PERSONNE       WHERE id_personne = 9000000000500;
    COMMIT;
END;
/
@@c1_c2_etat.sql etat_apres
BEGIN
    DBMS_OUTPUT.PUT_LINE('Avant : ' || :etat_avant);
    DBMS_OUTPUT.PUT_LINE('Apres : ' || :etat_apres);
    IF :etat_avant <> :etat_apres THEN
        RAISE_APPLICATION_ERROR(-20978, 'ECHEC : la base differe de l''etat initial');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK : etat initial retrouve. Nettoyage : tous les controles sont passes.');
END;
/
