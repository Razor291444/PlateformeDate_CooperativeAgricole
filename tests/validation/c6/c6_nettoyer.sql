-- c6_nettoyer.sql - COOP_C6 : retire le jeu d'essai avec le script commun.
@@c6_connexion.sql
DROP TRIGGER C6_INSCRIRE_GROUPE;
@../c1_c2_nettoyage.sql
DECLARE
    v_nb NUMBER;
BEGIN
    SELECT (SELECT COUNT(*) FROM COMMANDE) + (SELECT COUNT(*) FROM GROUPE) + (SELECT COUNT(*) FROM AUDIT_COMMANDE)
         + (SELECT COUNT(*) FROM PANIER) + (SELECT COUNT(*) FROM CLIENT_SOURCE) + (SELECT COUNT(*) FROM PERSONNE)
      INTO v_nb FROM DUAL;
    IF v_nb > 0 THEN
        RAISE_APPLICATION_ERROR(-20959, 'ECHEC C6 : ' || v_nb || ' ligne(s) restante(s)');
    END IF;
    DBMS_OUTPUT.PUT_LINE('OK    aucune donnee d''essai restante.');
END;
/
