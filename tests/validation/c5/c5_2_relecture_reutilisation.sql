/*
 * c5_2_relecture_reutilisation.sql - deuxieme connexion : relit l'annulation G
 * validee par la premiere, puis reutilise les places liberees (I).
 */
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200 TAB OFF FEEDBACK OFF TRIMSPOOL ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
VARIABLE groupe NUMBER
EXEC C5_OUTILS.connexion
EXEC SELECT MIN(id_groupe) INTO :groupe FROM ESSAI_C1C2_GROUPE;

PROMPT
PROMPT === G. Relecture depuis une nouvelle connexion ===
BEGIN
    C5_OUTILS.verifier('G : groupe et commandes conserves',
        '1 groupe : Angers 2 ANNULEE, Laval 3 ANNULEE, Le Mans 1 ANNULEE', C5_OUTILS.lignes_groupe(:groupe));
    C5_OUTILS.verifier('G : traces UPDATE',
        'CONFIRMEE 2 > ANNULEE 2, CONFIRMEE 3 > ANNULEE 3, CONFIRMEE 1 > ANNULEE 1',
        C5_OUTILS.traces_groupe(:groupe, 'UPDATE'));
    C5_OUTILS.verifier('G : traces INSERT d''origine',
        '- - > CONFIRMEE 2, - - > CONFIRMEE 3, - - > CONFIRMEE 1', C5_OUTILS.traces_groupe(:groupe, 'INSERT'));
    C5_OUTILS.verifier('G : places', 'Angers 0/10, Laval 0/5, Le Mans 0/3', C5_OUTILS.places);
    C5_OUTILS.verifier('G : totaux', 'groupes 1, commandes 3, traces 6', C5_OUTILS.compte);
END;
/

PROMPT
PROMPT === I. Reutilisation des places liberees ===
DECLARE
    v_g      NUMBER;
    v_code   NUMBER := 0;
    v_avant  VARCHAR2(32767);
BEGIN
    -- 3 places au Mans : demande refusee en B, quand 1 place etait prise.
    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000002, 9000000000004, 3);
    C5_OUTILS.ligne(9000000000001, 9000000000003, 5);
    C5_OUTILS.verifier('I : code', '0', TO_CHAR(C5_OUTILS.demander));
    v_g := C5_OUTILS.g_groupe;
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (v_g);
    COMMIT;
    C5_OUTILS.verifier('I : nouveau groupe', '1 groupe : Laval 5 CONFIRMEE, Le Mans 3 CONFIRMEE',
        C5_OUTILS.lignes_groupe(v_g));
    C5_OUTILS.verifier('I : places', 'Angers 0/10, Laval 5/5, Le Mans 3/3', C5_OUTILS.places);

    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    C5_OUTILS.ligne(9000000000001, 9000000000004, 1);
    C5_OUTILS.refus('I une place de plus', -20107, 'capacite 3, deja confirmees 3');

    -- Reconfirmer l'ancien groupe depasserait la capacite : refus du trigger C3.
    v_avant := C5_OUTILS.contenu;
    BEGIN
        UPDATE COMMANDE SET statut = 'CONFIRMEE' WHERE id_groupe = :groupe;
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    C5_OUTILS.verifier('I reconfirmer l''ancien groupe : code', '-20003', TO_CHAR(v_code));
    C5_OUTILS.identique('I reconfirmer l''ancien groupe : tables', v_avant, C5_OUTILS.contenu);
    ROLLBACK;
END;
/
EXEC C5_OUTILS.bilan('connexion 2 (G relu, I)')
