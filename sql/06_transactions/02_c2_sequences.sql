/*
 * 02_c2_sequences.sql - C2 : sequences des nouveaux groupes et commandes.
 *
 * Les identifiants charges sont conserves (G00001 est devenu 1). MAX(id) sert
 * une seule fois, ici, a placer la sequence apres l'existant ; a l'execution le
 * package n'utilise que NEXTVAL, sur en concurrence. Des trous sont normaux.
 *
 * Relancer ce script apres tout nouveau chargement : une sequence en retard est
 * recreee, une sequence deja en avance est conservee. NOCACHE rend LAST_NUMBER
 * exact, ce dont depend cette comparaison.
 */
PROMPT === C2 : sequences ===

DECLARE
    v_max NUMBER;

    PROCEDURE aligner(p_sequence IN VARCHAR2, p_max IN NUMBER) IS
        v_prochain NUMBER;
    BEGIN
        SELECT MAX(last_number) INTO v_prochain
          FROM USER_SEQUENCES WHERE sequence_name = p_sequence;

        IF v_prochain > p_max THEN
            DBMS_OUTPUT.PUT_LINE('Conservee : ' || p_sequence
                || ', prochaine valeur ' || v_prochain);
            RETURN;
        END IF;
        IF v_prochain IS NOT NULL THEN
            EXECUTE IMMEDIATE 'DROP SEQUENCE ' || p_sequence;
        END IF;
        EXECUTE IMMEDIATE 'CREATE SEQUENCE ' || p_sequence
            || ' START WITH ' || TO_CHAR(p_max + 1, 'TM9') || ' NOCACHE';
        DBMS_OUTPUT.PUT_LINE('Creee : ' || p_sequence
            || ', prochaine valeur ' || TO_CHAR(p_max + 1, 'TM9'));
    END;
BEGIN
    SELECT NVL(MAX(id_groupe), 0) INTO v_max FROM GROUPE;
    aligner('SEQ_GROUPE', v_max);

    -- Le journal est pris en compte : l'identifiant d'une commande supprimee
    -- mais tracee ne doit pas designer ensuite une autre commande.
    SELECT GREATEST(
               (SELECT NVL(MAX(id_commande), 0) FROM COMMANDE),
               (SELECT NVL(MAX(id_commande), 0) FROM AUDIT_COMMANDE))
      INTO v_max
      FROM DUAL;
    aligner('SEQ_COMMANDE', v_max);
END;
/
