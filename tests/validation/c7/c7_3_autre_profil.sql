-- c7_3_autre_profil.sql <attendu dans COMMANDE> - autre compte, droits abusifs de
-- lecture, politiques actives.
@@c7_connexion.sql
DECLARE
@@c7_assertions.sql
BEGIN
    lit('C table COMMANDE', par_site('COOP_C7.COMMANDE'), '&1');
    IF USER <> 'C7_AUDITEUR' THEN
        lit('C coordonnees de CLIENT_SOURCE', 'SELECT COUNT(*) || '' clients, '' || COUNT(email_source) || '' courriel, ''
              || COUNT(telephone_source) || '' telephone'' FROM COOP_C7.CLIENT_SOURCE', '2 clients, 0 courriel, 0 telephone');
    ELSE
        lit('B journal d''audit', 'SELECT COUNT(*) FROM COOP_C7.V_AUDIT_COMMANDE', '4');
    END IF;
    bilan(USER);
END;
/
EXIT
