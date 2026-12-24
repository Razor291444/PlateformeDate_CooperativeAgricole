/*
 * a5_inscrire.sql  (Ahmed Moubarak LAHLYAL)
 * A5 : encadre chaque CREATE des scripts a5_*. La variable JETON doit etre definie.
 *
 *   @@a5_inscrire.sql AVANT NOM TABLE|VIEW     annonce la creation
 *   CREATE ...                                 jamais OR REPLACE
 *   @@a5_inscrire.sql APRES NOM TABLE|VIEW     note OBJECT_ID, date, empreinte de la vue
 *
 * Un CREATE valide aussitot : creation et inscription NE SONT PAS atomiques. Une
 * interruption entre les deux laisse une annonce sans OBJECT_ID ; a5_99_nettoyer.sql
 * ne supprime alors pas l'objet, faute de preuve.
 */
SET SERVEROUTPUT ON FORMAT WRAPPED VERIFY OFF FEEDBACK OFF
DECLARE
    v_nb NUMBER;
BEGIN
    -- Le registre est-il bien celui de cette execution ?
    SELECT COUNT(*) INTO v_nb
      FROM A5_REGISTRE r JOIN USER_OBJECTS o ON o.object_name = r.nom AND o.object_type = r.type AND o.object_id = r.object_id
     WHERE r.nom = 'A5_REGISTRE' AND r.jeton = '&JETON';
    IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20512, 'REFUS : A5_REGISTRE n''est pas le registre de cette execution'); END IF;

    IF '&1' = 'AVANT' THEN
        SELECT COUNT(*) INTO v_nb FROM USER_OBJECTS WHERE object_name = '&2';
        IF v_nb > 0 THEN RAISE_APPLICATION_ERROR(-20511, 'REFUS : &2 existe deja. Il n''est pas modifie'); END IF;
        INSERT INTO A5_REGISTRE (jeton, ordre, nom, type)
        SELECT '&JETON', MAX(ordre) + 1, '&2', '&3' FROM A5_REGISTRE;
    ELSE
        UPDATE A5_REGISTRE r
           SET (object_id, cree_le) = (SELECT o.object_id, o.created FROM USER_OBJECTS o WHERE o.object_name = r.nom AND o.object_type = r.type),
               empreinte_vue = (SELECT STANDARD_HASH(v.text_vc, 'SHA256') FROM USER_VIEWS v WHERE v.view_name = r.nom AND r.type = 'VIEW')
         WHERE r.nom = '&2' AND r.type = '&3' AND r.jeton = '&JETON' AND r.object_id IS NULL;
        IF SQL%ROWCOUNT <> 1 THEN RAISE_APPLICATION_ERROR(-20513, 'Inscription impossible : &2'); END IF;
        SELECT COUNT(*) INTO v_nb FROM A5_REGISTRE WHERE nom = '&2' AND object_id IS NOT NULL;
        IF v_nb <> 1 THEN RAISE_APPLICATION_ERROR(-20513, 'Objet absent apres sa creation : &2'); END IF;
    END IF;
    COMMIT;
END;
/
