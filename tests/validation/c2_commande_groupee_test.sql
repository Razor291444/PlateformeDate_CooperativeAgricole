/*
 * c2_commande_groupee_test.sql - scenarios A a G de C2, plus deux complements :
 *   H sur-reservations historiques, I erreur pendant les insertions.
 * Memes prerequis et meme conduite en cas d'arret que la demo C1.
 *
 * Portee : une seule base centrale et une seule session. Ni liens de base, ni
 * demonstration a deux sessions : l'attente de verrou n'est pas testee ici.
 */
SET SERVEROUTPUT ON
SET LINESIZE 180
SET TAB OFF
SET PAGESIZE 100
SET FEEDBACK OFF
SET TRIMSPOOL ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

VARIABLE etat_avant VARCHAR2(400)
VARIABLE etat_apres VARCHAR2(400)
VARIABLE id_groupe NUMBER
@@c1_c2_etat.sql etat_avant
@@c1_c2_jeu_essai.sql

COLUMN ville FORMAT A10
COLUMN statut FORMAT A10
COLUMN id_panier FORMAT 9999999999999

PROMPT
PROMPT === A. Groupe realisable sur trois sites ; l'appelant valide ===
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_d      TIMESTAMP := TIMESTAMP '2030-05-01 09:00:00';
BEGIN
    v_lignes.EXTEND(3);
    v_lignes(1).id_client_source := 9000000000001; v_lignes(1).id_panier := 9000000000004;
    v_lignes(1).nb_places := 2; v_lignes(1).date_commande := v_d;  -- montant calcule
    v_lignes(2).id_client_source := 9000000000001; v_lignes(2).id_panier := 9000000000002;
    v_lignes(2).nb_places := 4; v_lignes(2).montant := 50; v_lignes(2).date_commande := v_d;
    v_lignes(3).id_client_source := 9000000000002; v_lignes(3).id_panier := 9000000000003;
    v_lignes(3).nb_places := 1; v_lignes(3).montant := 20; -- date courante
    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, :id_groupe);
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (:id_groupe); -- pour le nettoyage
    COMMIT;
END;
/
SELECT c.id_groupe, c.id_commande, s.ville, c.id_panier, c.nb_places, c.montant, c.statut
  FROM COMMANDE c
  JOIN PANIER p ON p.id_panier = c.id_panier
  JOIN SITE s   ON s.id_site = p.id_site
 WHERE c.id_groupe = :id_groupe
 ORDER BY c.id_commande;
DECLARE
    v_cmd NUMBER; v_sites NUMBER; v_places NUMBER; v_montant NUMBER; v_audit NUMBER; v_grp NUMBER;
BEGIN
    SELECT COUNT(*), COUNT(DISTINCT p.id_site), SUM(c.nb_places), SUM(c.montant)
      INTO v_cmd, v_sites, v_places, v_montant
      FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier
     WHERE c.id_groupe = :id_groupe AND c.statut = 'CONFIRMEE';
    SELECT COUNT(*) INTO v_audit FROM AUDIT_COMMANDE
     WHERE nouvel_id_groupe = :id_groupe AND operation = 'INSERT';
    SELECT COUNT(*) INTO v_grp FROM GROUPE WHERE id_groupe = :id_groupe;
    IF v_grp <> 1 OR v_cmd <> 3 OR v_sites <> 3 OR v_places <> 7
       OR v_montant <> 86 OR v_audit <> 3 THEN
        RAISE_APPLICATION_ERROR(-20976, 'ECHEC A');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK A : groupe ' || :id_groupe
        || ', 3 commandes, 3 sites, 7 places, montant 86, 3 traces d''audit.');
END;
/

PROMPT
PROMPT === B, C, D, E. Refus : code attendu et aucune ecriture ===
DECLARE
    -- Il reste 6 places a Angers, 4 a Laval, 1 au Mans.
    c_ok CONSTANT NUMBER := 9000000000002; -- panier d'Angers
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes;
    v_refus  NUMBER := 0;

    PROCEDURE ligne(p_client NUMBER, p_panier NUMBER, p_places NUMBER,
                    p_montant NUMBER DEFAULT NULL,
                    p_date TIMESTAMP DEFAULT TIMESTAMP '2030-05-01 09:00:00') IS
    BEGIN
        v_lignes.EXTEND;
        v_lignes(v_lignes.LAST).id_client_source := p_client;
        v_lignes(v_lignes.LAST).id_panier        := p_panier;
        v_lignes(v_lignes.LAST).nb_places        := p_places;
        v_lignes(v_lignes.LAST).montant          := p_montant;
        v_lignes(v_lignes.LAST).date_commande    := p_date;
    END;

    -- Chaque demande commence par une ligne realisable a Angers.
    PROCEDURE debut IS
    BEGIN
        v_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
        ligne(9000000000001, c_ok, 1);
    END;

    FUNCTION etat RETURN VARCHAR2 IS
        v VARCHAR2(200);
    BEGIN
        SELECT (SELECT COUNT(*) FROM GROUPE) || '/' || (SELECT COUNT(*) FROM COMMANDE)
            || '/' || (SELECT COUNT(*) FROM AUDIT_COMMANDE) INTO v FROM DUAL;
        RETURN v;
    END;

    PROCEDURE attendre(p_libelle VARCHAR2, p_code PLS_INTEGER) IS
        v_avant   VARCHAR2(200) := etat;
        v_groupe  NUMBER;
        v_code    PLS_INTEGER := 0;
        v_message VARCHAR2(4000);
    BEGIN
        BEGIN
            PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                v_message := SUBSTR(SQLERRM, 1, INSTR(SQLERRM || CHR(10), CHR(10)) - 1);
        END;
        -- Lu dans la meme transaction, sans ROLLBACK de l'appelant.
        IF v_code <> p_code OR etat <> v_avant OR v_groupe IS NOT NULL THEN
            RAISE_APPLICATION_ERROR(-20976, 'ECHEC ' || p_libelle || ' : ' || v_code
                || ' ' || v_message || ' ; avant ' || v_avant || ' apres ' || etat);
        END IF;
        v_refus := v_refus + 1;
        DBMS_OUTPUT.PUT_LINE('REFUSE ' || p_libelle || CHR(10) || '       ' || v_message);
    END;
BEGIN
    debut; ligne(9000000000002, 9000000000004, 2);
    attendre('B  Angers possible, Le Mans plein', -20107);

    debut; ligne(9000000000002, 8999999999999, 1);
    attendre('C1 panier inexistant', -20105);
    debut; ligne(8999999999999, 9000000000003, 1);
    attendre('C2 client inexistant', -20104);

    debut; ligne(9000000000002, 9000000000003, 0);
    attendre('D1 quantite nulle', -20102);
    debut; ligne(9000000000002, 9000000000003, 1.5);
    attendre('D2 quantite fractionnaire', -20102);
    debut; ligne(9000000000002, 9000000000003, NULL);
    attendre('D3 quantite absente', -20102);
    debut; ligne(9000000000002, 9000000000003, 1, -20);
    attendre('D4 montant negatif', -20103);
    debut; ligne(9000000000002, 9000000000003, 1, 20.005);
    attendre('D5 montant a trois decimales', -20103);
    debut; ligne(9000000000002, 9000000000003, 1, 20, TIMESTAMP '2030-06-01 10:00:01');
    attendre('D6 date posterieure au debut', -20106);
    debut; ligne(NULL, 9000000000003, 1);
    attendre('D7 client absent', -20101);
    v_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    attendre('D8 demande vide', -20100);

    debut; ligne(9000000000001, 9000000000003, 2); ligne(9000000000002, 9000000000003, 3);
    attendre('E1 Laval 2 + 3 places pour 4 restantes', -20107);

    DBMS_OUTPUT.PUT_LINE('OK B, C, D, E1 : ' || v_refus || ' refus, aucune ecriture.');
END;
/

PROMPT
PROMPT === E2. Cumul exactement egal aux places restantes : accepte ===
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_groupe NUMBER; v_nb NUMBER; v_places NUMBER;
BEGIN
    v_lignes.EXTEND(2);
    FOR i IN 1 .. 2 LOOP
        v_lignes(i).id_client_source := 9000000000000 + i;
        v_lignes(i).id_panier := 9000000000003;
        v_lignes(i).nb_places := 2;
    END LOOP;
    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
    SELECT COUNT(*), SUM(nb_places) INTO v_nb, v_places FROM COMMANDE WHERE id_groupe = v_groupe;
    ROLLBACK;
    IF v_nb <> 2 OR v_places <> 4 THEN RAISE_APPLICATION_ERROR(-20976, 'ECHEC E2'); END IF;
    DBMS_OUTPUT.PUT_LINE('OK E2 : 2 + 2 places pour 4 restantes.');
END;
/

PROMPT
PROMPT === F et I. Echecs apres une operation anterieure de l'appelant ===
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_groupe NUMBER; v_seq NUMBER; v_cmd NUMBER; v_audit NUMBER; v_grp NUMBER; v_grp0 NUMBER;

    PROCEDURE verifier(p_libelle VARCHAR2, p_code PLS_INTEGER, p_cmd NUMBER) IS
        v_code PLS_INTEGER := 0;
    BEGIN
        BEGIN
            PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                DBMS_OUTPUT.PUT_LINE('REFUSE ' || p_libelle || ' : '
                    || SUBSTR(SQLERRM, 1, INSTR(SQLERRM || CHR(10), CHR(10)) - 1));
        END;
        -- Commandes du groupe A (3) + operations anterieures de l'appelant.
        SELECT COUNT(*) INTO v_cmd   FROM COMMANDE
         WHERE id_panier IN (9000000000002, 9000000000003, 9000000000004);
        SELECT COUNT(*) INTO v_audit FROM AUDIT_COMMANDE
         WHERE nouvel_id_panier IN (9000000000002, 9000000000003, 9000000000004);
        SELECT COUNT(*) INTO v_grp   FROM GROUPE;
        IF v_code <> p_code OR v_cmd <> 3 + p_cmd OR v_audit <> 3 + p_cmd OR v_grp <> v_grp0 THEN
            RAISE_APPLICATION_ERROR(-20976, 'ECHEC ' || p_libelle || ' code=' || v_code
                || ' commandes=' || v_cmd || ' traces=' || v_audit);
        END IF;
        DBMS_OUTPUT.PUT_LINE('OK ' || p_libelle || ' : ' || p_cmd
            || ' operation(s) anterieure(s) et leur trace intactes, rien du groupe.');
    END;

    PROCEDURE commande_directe(p_id NUMBER) IS
    BEGIN
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                              nb_places, montant, statut)
        VALUES (p_id, 9000000000001, 9000000000002,
                TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
    END;
BEGIN
    SELECT COUNT(*) INTO v_grp0 FROM GROUPE;
    v_lignes.EXTEND(2);
    v_lignes(1).id_client_source := 9000000000001;
    v_lignes(1).id_panier := 9000000000002; v_lignes(1).nb_places := 1;
    v_lignes(2).id_client_source := 9000000000002;
    v_lignes(2).id_panier := 9000000000004; v_lignes(2).nb_places := 2;

    commande_directe(9000000000201);
    SAVEPOINT savepoint_appelant;
    verifier('F capacite', -20107, 1);
    ROLLBACK TO SAVEPOINT savepoint_appelant;
    DBMS_OUTPUT.PUT_LINE('OK F : le point de sauvegarde de l''appelant reste utilisable.');

    -- I : la 2e insertion du package heurte un identifiant deja pris, donc apres
    -- l'ecriture reelle du groupe et de la 1re commande.
    SELECT SEQ_COMMANDE.NEXTVAL INTO v_seq FROM DUAL;
    commande_directe(v_seq + 2);
    v_lignes(2).nb_places := 1;
    verifier('I erreur a la 2e insertion', -1, 2);
    ROLLBACK;
END;
/

PROMPT
PROMPT === G. ROLLBACK de l'appelant apres un succes ===
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
    v_groupe NUMBER; v_grp NUMBER; v_cmd NUMBER; v_audit NUMBER;

    PROCEDURE compter(p_moment VARCHAR2, p_grp NUMBER, p_cmd NUMBER) IS
    BEGIN
        SELECT COUNT(*) INTO v_grp   FROM GROUPE         WHERE id_groupe = v_groupe;
        SELECT COUNT(*) INTO v_cmd   FROM COMMANDE       WHERE id_groupe = v_groupe;
        SELECT COUNT(*) INTO v_audit FROM AUDIT_COMMANDE WHERE nouvel_id_groupe = v_groupe;
        DBMS_OUTPUT.PUT_LINE(p_moment || ' : groupe=' || v_grp || ' commandes=' || v_cmd
            || ' traces=' || v_audit);
        IF v_grp <> p_grp OR v_cmd <> p_cmd OR v_audit <> p_cmd THEN
            RAISE_APPLICATION_ERROR(-20976, 'ECHEC G ' || p_moment);
        END IF;
    END;
BEGIN
    v_lignes.EXTEND(2);
    v_lignes(1).id_client_source := 9000000000001;
    v_lignes(1).id_panier := 9000000000002; v_lignes(1).nb_places := 1;
    v_lignes(2).id_client_source := 9000000000002;
    v_lignes(2).id_panier := 9000000000003; v_lignes(2).nb_places := 1;
    PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
    compter('Avant ROLLBACK', 1, 2);
    ROLLBACK;
    compter('Apres ROLLBACK', 0, 0);
    DBMS_OUTPUT.PUT_LINE('OK G');
END;
/

PROMPT
PROMPT === H. Paniers historiques en sur-reservation : aucune place ajoutee ===
DECLARE
    v_lignes PKG_COMMANDE_GROUPEE.t_lignes;
    v_groupe NUMBER; v_total NUMBER := 0; v_refus NUMBER := 0; v_places0 NUMBER; v_places NUMBER;
BEGIN
    SELECT SUM(nb_places) INTO v_places0 FROM COMMANDE WHERE statut = 'CONFIRMEE';
    FOR r IN (
        SELECT p.id_panier, p.debut
          FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier AND c.statut = 'CONFIRMEE'
         GROUP BY p.id_panier, p.debut, p.capacite
        HAVING SUM(c.nb_places) > p.capacite
         ORDER BY p.id_panier
    ) LOOP
        v_total := v_total + 1;
        v_lignes := PKG_COMMANDE_GROUPEE.t_lignes();
        v_lignes.EXTEND(2);
        v_lignes(1).id_client_source := 9000000000001;
        v_lignes(1).id_panier := 9000000000002; v_lignes(1).nb_places := 1;
        v_lignes(2).id_client_source := 9000000000001;
        v_lignes(2).id_panier := r.id_panier; v_lignes(2).nb_places := 1;
        v_lignes(2).date_commande := r.debut;
        BEGIN
            PKG_COMMANDE_GROUPEE.passer_commande(v_lignes, v_groupe);
        EXCEPTION
            WHEN PKG_COMMANDE_GROUPEE.e_capacite_depassee THEN
                v_refus := v_refus + 1;
                IF v_refus = 1 THEN
                    DBMS_OUTPUT.PUT_LINE('Exemple : '
                        || SUBSTR(SQLERRM, 1, INSTR(SQLERRM || CHR(10), CHR(10)) - 1));
                END IF;
        END;
    END LOOP;
    SELECT SUM(nb_places) INTO v_places FROM COMMANDE WHERE statut = 'CONFIRMEE';
    ROLLBACK;
    IF v_total = 0 OR v_refus <> v_total OR v_places <> v_places0 THEN
        RAISE_APPLICATION_ERROR(-20976, 'ECHEC H : ' || v_refus || '/' || v_total);
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK H : ' || v_refus || '/' || v_total
        || ' groupes refuses ; places confirmees inchangees (' || v_places || ').');
END;
/

PROMPT
PROMPT === Nettoyage et retour a l'etat initial ===
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
BEGIN
    DBMS_OUTPUT.PUT_LINE('Avant : ' || :etat_avant);
    DBMS_OUTPUT.PUT_LINE('Apres : ' || :etat_apres);
    IF :etat_avant = :etat_apres THEN
        DBMS_OUTPUT.PUT_LINE('OK : etat initial retrouve. C2 : tous les controles sont passes.');
    ELSE
        RAISE_APPLICATION_ERROR(-20976, 'ECHEC : la base differe de l''etat initial');
    END IF;
END;
/
