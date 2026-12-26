/*
 * c1_triggers_audit_demo.sql - demonstrations C1.
 * Prerequis : sql/06_transactions/00_installer_c1_c2.sql, donnees chargees.
 * S'arrete avec un code d'erreur au premier ecart ; en cas d'arret, lancer
 * c1_c2_nettoyage.sql.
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
@@c1_c2_etat.sql etat_avant
@@c1_c2_jeu_essai.sql

EXEC DBMS_SESSION.SET_IDENTIFIER('demo-c1');

COLUMN operation FORMAT A7
COLUMN auteur FORMAT A20
COLUMN instant FORMAT A19
COLUMN statut FORMAT A22
COLUMN places FORMAT A8
COLUMN montant FORMAT A14
COLUMN id_commande FORMAT 9999999999999

PROMPT
PROMPT === C1.1 INSERT accepte et trace (COMMIT) ===
INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                      nb_places, montant, statut)
VALUES (9000000000101, 9000000000001, 9000000000004,
        TIMESTAMP '2030-05-01 09:00:00', 1, 8, 'CONFIRMEE');
COMMIT;

PROMPT === C1.2 UPDATE trace avec anciennes et nouvelles valeurs (COMMIT) ===
UPDATE COMMANDE SET nb_places = 2, montant = 16 WHERE id_commande = 9000000000101;
UPDATE COMMANDE SET statut = 'ANNULEE'          WHERE id_commande = 9000000000101;
COMMIT;

PROMPT === C1.3 DELETE trace ; la trace survit a la commande (COMMIT) ===
DELETE FROM COMMANDE WHERE id_commande = 9000000000101;
COMMIT;

SELECT operation, utilisateur_bd || '/' || utilisateur_appli AS auteur,
       TO_CHAR(horodatage, 'YYYY-MM-DD HH24:MI:SS') AS instant, id_commande,
       ancien_statut || '>' || nouveau_statut AS statut,
       ancien_nb_places || '>' || nouveau_nb_places AS places,
       ancien_montant || '>' || nouveau_montant AS montant
  FROM AUDIT_COMMANDE
 WHERE id_commande = 9000000000101
 ORDER BY id_audit;

DECLARE
    v_nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nb
      FROM AUDIT_COMMANDE
     WHERE id_commande = 9000000000101
       AND utilisateur_bd = USER AND utilisateur_appli = 'demo-c1'
       AND (   (operation = 'INSERT' AND ancien_statut IS NULL AND nouveau_statut = 'CONFIRMEE'
                AND nouveau_nb_places = 1 AND nouveau_montant = 8)
            OR (operation = 'UPDATE' AND ancien_nb_places = 1 AND nouveau_nb_places = 2
                AND ancien_montant = 8 AND nouveau_montant = 16)
            OR (operation = 'UPDATE' AND ancien_statut = 'CONFIRMEE' AND nouveau_statut = 'ANNULEE')
            OR (operation = 'DELETE' AND ancien_statut = 'ANNULEE' AND nouveau_statut IS NULL
                AND ancien_id_panier = 9000000000004));
    IF v_nb <> 4 THEN
        RAISE_APPLICATION_ERROR(-20974, 'ECHEC C1.1-C1.3 : ' || v_nb || '/4 traces conformes');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK C1.1 C1.2 C1.3 : 1 INSERT, 2 UPDATE, 1 DELETE traces.');
END;
/

PROMPT
PROMPT === C1.4 Regle metier : TRG_CMD_CAPACITE et TRG_CMD_R08 (Ruben) ===
DECLARE
    v_cmd   NUMBER;
    v_audit NUMBER;

    PROCEDURE inserer(p_id NUMBER, p_places NUMBER, p_date TIMESTAMP) IS
    BEGIN
        INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                              nb_places, montant, statut)
        VALUES (p_id, 9000000000001, 9000000000004, p_date, p_places, 8 * p_places, 'CONFIRMEE');
    END;

    PROCEDURE attendre_refus(p_libelle VARCHAR2, p_code PLS_INTEGER, p_places NUMBER,
                             p_date TIMESTAMP) IS
    BEGIN
        inserer(9000000000103, p_places, p_date);
        RAISE_APPLICATION_ERROR(-20975, 'ECHEC : ' || p_libelle || ' accepte');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE <> p_code THEN RAISE; END IF;
            DBMS_OUTPUT.PUT_LINE('REFUSE  ' || p_libelle || ' : '
                || SUBSTR(SQLERRM, 1, INSTR(SQLERRM || CHR(10), CHR(10)) - 1));
    END;
BEGIN
    inserer(9000000000102, 3, TIMESTAMP '2030-05-01 09:00:00');
    DBMS_OUTPUT.PUT_LINE('ACCEPTE 3 places pour une capacite de 3');
    attendre_refus('1 place de plus', -20003, 1, TIMESTAMP '2030-05-01 09:00:00');
    attendre_refus('commande apres le debut', -20001, 1, TIMESTAMP '2030-06-01 10:00:01');

    SELECT COUNT(*) INTO v_cmd   FROM COMMANDE       WHERE id_commande = 9000000000103;
    SELECT COUNT(*) INTO v_audit FROM AUDIT_COMMANDE WHERE id_commande = 9000000000103;
    IF v_cmd + v_audit <> 0 THEN
        RAISE_APPLICATION_ERROR(-20974, 'ECHEC C1.4 : une insertion refusee a laisse des lignes');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK C1.4 : ni commande ni trace pour les insertions refusees.');
    ROLLBACK;
END;
/

PROMPT
PROMPT === C1.5 ROLLBACK : la commande et sa trace disparaissent ensemble ===
DECLARE
    v_cmd   NUMBER;
    v_audit NUMBER;

    PROCEDURE compter IS
    BEGIN
        SELECT COUNT(*) INTO v_cmd   FROM COMMANDE       WHERE id_commande = 9000000000104;
        SELECT COUNT(*) INTO v_audit FROM AUDIT_COMMANDE WHERE id_commande = 9000000000104;
    END;
BEGIN
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande,
                          nb_places, montant, statut)
    VALUES (9000000000104, 9000000000001, 9000000000004,
            TIMESTAMP '2030-05-01 09:00:00', 1, 8, 'CONFIRMEE');
    UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = 9000000000104;
    compter;
    DBMS_OUTPUT.PUT_LINE('Avant ROLLBACK : commandes=' || v_cmd || ' traces=' || v_audit);
    IF v_cmd <> 1 OR v_audit <> 2 THEN
        RAISE_APPLICATION_ERROR(-20974, 'ECHEC C1.5 avant ROLLBACK');
    END IF;
    ROLLBACK;
    compter;
    DBMS_OUTPUT.PUT_LINE('Apres ROLLBACK : commandes=' || v_cmd || ' traces=' || v_audit);
    IF v_cmd <> 0 OR v_audit <> 0 THEN
        RAISE_APPLICATION_ERROR(-20974, 'ECHEC C1.5 apres ROLLBACK');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK C1.5');
END;
/

PROMPT
PROMPT === Constat (sans critere de reussite) : annuler une commande d'un panier
PROMPT === historique deja en sur-reservation ; tout est annule ensuite ===
DECLARE
    v_acceptees NUMBER := 0;
    v_refusees  NUMBER := 0;
    v_paniers   NUMBER := 0;
BEGIN
    FOR r IN (
        SELECT c.id_panier, MIN(c.id_commande) AS id_commande
          FROM COMMANDE c JOIN PANIER p ON p.id_panier = c.id_panier
         WHERE c.statut = 'CONFIRMEE'
         GROUP BY c.id_panier, p.capacite
        HAVING SUM(c.nb_places) > p.capacite
    ) LOOP
        v_paniers := v_paniers + 1;
        BEGIN
            UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = r.id_commande;
            v_acceptees := v_acceptees + 1;
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE <> -20003 THEN RAISE; END IF;
                v_refusees := v_refusees + 1;
        END;
    END LOOP;
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Paniers en sur-reservation : ' || v_paniers
        || ' ; annulation d''une commande : ' || v_acceptees || ' acceptee(s), '
        || v_refusees || ' refusee(s) par ORA-20003');
END;
/

PROMPT
PROMPT === Nettoyage et retour a l'etat initial ===
EXEC DBMS_SESSION.CLEAR_IDENTIFIER;
@@c1_c2_nettoyage.sql
@@c1_c2_etat.sql etat_apres
BEGIN
    DBMS_OUTPUT.PUT_LINE('Avant : ' || :etat_avant);
    DBMS_OUTPUT.PUT_LINE('Apres : ' || :etat_apres);
    IF :etat_avant = :etat_apres THEN
        DBMS_OUTPUT.PUT_LINE('OK : etat initial retrouve. C1 : tous les controles sont passes.');
    ELSE
        RAISE_APPLICATION_ERROR(-20974, 'ECHEC : la base differe de l''etat initial');
    END IF;
END;
/
