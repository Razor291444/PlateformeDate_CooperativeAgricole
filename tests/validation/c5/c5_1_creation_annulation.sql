/*
 * c5_1_creation_annulation.sql - premiere connexion : scenarios A a H, puis G
 * valide par COMMIT. Paniers : Angers 10 places, Laval 5, Le Mans 3.
 */
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200 TAB OFF FEEDBACK OFF TRIMSPOOL ON
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
VARIABLE groupe NUMBER
EXEC C5_OUTILS.connexion
@../c1_c2_jeu_essai.sql

PROMPT
PROMPT === A. Groupe de reference sur trois sites, valide ===
BEGIN
    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 2);
    C5_OUTILS.ligne(9000000000001, 9000000000003, 3);
    C5_OUTILS.ligne(9000000000002, 9000000000004, 1);
    C5_OUTILS.verifier('A : code', '0', TO_CHAR(C5_OUTILS.demander));
    :groupe := C5_OUTILS.g_groupe;
    INSERT INTO ESSAI_C1C2_GROUPE (id_groupe) VALUES (:groupe);  -- pour le nettoyage
    COMMIT;
    C5_OUTILS.verifier('A : commandes',
        '1 groupe : Angers 2 CONFIRMEE, Laval 3 CONFIRMEE, Le Mans 1 CONFIRMEE',
        C5_OUTILS.lignes_groupe(:groupe));
    C5_OUTILS.verifier('A : traces INSERT', '- - > CONFIRMEE 2, - - > CONFIRMEE 3, - - > CONFIRMEE 1',
        C5_OUTILS.traces_groupe(:groupe, 'INSERT'));
    C5_OUTILS.verifier('A : places', 'Angers 2/10, Laval 3/5, Le Mans 1/3', C5_OUTILS.places);
END;
/

PROMPT
PROMPT === B. Angers et Laval possibles, Le Mans impossible ===
DECLARE
    v_avant VARCHAR2(32767) := C5_OUTILS.contenu;
BEGIN
    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    C5_OUTILS.ligne(9000000000001, 9000000000003, 1);
    C5_OUTILS.ligne(9000000000002, 9000000000004, 3);
    C5_OUTILS.refus('B', -20107, 'panier 9000000000004 (site 4), capacite 3, deja confirmees 1');
    COMMIT;   -- l'appelant valide quand meme : rien ne doit etre devenu persistant
    C5_OUTILS.identique('B : apres COMMIT de l''appelant', v_avant, C5_OUTILS.contenu);
END;
/

PROMPT
PROMPT === C. References et valeurs invalides, apres une ligne valable ===
DECLARE
    PROCEDURE debut IS
    BEGIN
        C5_OUTILS.nouvelle_demande;
        C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    END;
BEGIN
    debut; C5_OUTILS.ligne(8999999999999, 9000000000003, 1);
    C5_OUTILS.refus('C client inexistant', -20104, 'Ligne 2 : R06 client source inexistant (8999999999999)');
    debut; C5_OUTILS.ligne(9000000000002, 8999999999999, 1);
    C5_OUTILS.refus('C panier inexistant', -20105, 'R06 panier inexistant (8999999999999)');
    debut; C5_OUTILS.ligne(9000000000002, 9000000000003, 0);
    C5_OUTILS.refus('C quantite invalide', -20102, 'Ligne 2 : R09 quantite invalide (0)');
    debut; C5_OUTILS.ligne(9000000000002, 9000000000003, 1, -20);
    C5_OUTILS.refus('C montant invalide', -20103, 'Ligne 2 : R07 montant invalide (-20)');
    debut; C5_OUTILS.ligne(9000000000002, 9000000000003, 1, 20, TIMESTAMP '2030-06-01 10:00:01');
    C5_OUTILS.refus('C date incoherente', -20106, 'Ligne 2 : R08 date de commande 2030-06-01 10:00:01');
END;
/

PROMPT
PROMPT === D. Erreur apres une premiere commande reellement ecrite ===
BEGIN
    DBMS_OUTPUT.PUT_LINE('Avant l''appel              : ' || C5_OUTILS.compte);
    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    C5_OUTILS.ligne(9000000000001, 9000000000003, 1);
    C5_ERREUR.armer('INSERT', 2);
    C5_OUTILS.refus('D', -20930, 'Erreur volontaire du test C5');
    -- Reference : 1 groupe, 3 commandes, 3 traces. Une ligne de plus partout.
    C5_OUTILS.verifier('D : ecrit au moment de l''erreur', 'groupes 2, commandes 4, traces 4', C5_ERREUR.constat);
    C5_OUTILS.verifier('D : apres l''erreur', 'groupes 1, commandes 3, traces 3', C5_OUTILS.compte);
END;
/

PROMPT
PROMPT === E. Operations anterieures de l'appelant ===
DECLARE
    v_avant VARCHAR2(32767) := C5_OUTILS.contenu;

    PROCEDURE commande_directe(p_attendu VARCHAR2, p_libelle VARCHAR2) IS
        v_places NUMBER;
        v_traces NUMBER;
    BEGIN
        SELECT NVL(MAX(nb_places), 0) INTO v_places FROM COMMANDE WHERE id_commande = 9000000000201;
        SELECT COUNT(*) INTO v_traces FROM AUDIT_COMMANDE WHERE id_commande = 9000000000201;
        C5_OUTILS.verifier(p_libelle, p_attendu, v_places || ' place(s), ' || v_traces || ' trace(s)');
    END;
BEGIN
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
    VALUES (9000000000201, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
    SAVEPOINT avant_modification;
    UPDATE COMMANDE SET nb_places = 2, montant = 25 WHERE id_commande = 9000000000201;

    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    C5_OUTILS.ligne(9000000000002, 9000000000004, 3);
    C5_OUTILS.refus('E refus de capacite', -20107, 'panier 9000000000004');
    commande_directe('2 place(s), 2 trace(s)', 'E : commande anterieure de l''appelant');

    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 1);
    C5_OUTILS.ligne(9000000000001, 9000000000003, 1);
    C5_ERREUR.armer('INSERT', 2);
    C5_OUTILS.refus('E erreur en cours d''ecriture', -20930, 'Erreur volontaire du test C5');
    commande_directe('2 place(s), 2 trace(s)', 'E : commande anterieure de l''appelant');

    ROLLBACK TO SAVEPOINT avant_modification;
    commande_directe('1 place(s), 1 trace(s)', 'E : retour au point de sauvegarde de l''appelant');
    ROLLBACK;
    C5_OUTILS.identique('E : apres ROLLBACK de l''appelant', v_avant, C5_OUTILS.contenu);
END;
/

PROMPT
PROMPT === F. ROLLBACK de l'appelant apres une reservation reussie ===
DECLARE
    v_avant VARCHAR2(32767) := C5_OUTILS.contenu;
    v_g     NUMBER;
BEGIN
    C5_OUTILS.nouvelle_demande;
    C5_OUTILS.ligne(9000000000001, 9000000000002, 4);
    C5_OUTILS.ligne(9000000000002, 9000000000003, 2);
    C5_OUTILS.verifier('F : code', '0', TO_CHAR(C5_OUTILS.demander));
    v_g := C5_OUTILS.g_groupe;
    C5_OUTILS.verifier('F : dans la transaction', '1 groupe : Angers 4 CONFIRMEE, Laval 2 CONFIRMEE',
        C5_OUTILS.lignes_groupe(v_g));
    C5_OUTILS.verifier('F : traces', '- - > CONFIRMEE 4, - - > CONFIRMEE 2', C5_OUTILS.traces_groupe(v_g, 'INSERT'));
    C5_OUTILS.verifier('F : places', 'Angers 6/10, Laval 5/5, Le Mans 1/3', C5_OUTILS.places);
    ROLLBACK;
    C5_OUTILS.verifier('F : apres ROLLBACK', '0 groupe : aucune commande', C5_OUTILS.lignes_groupe(v_g));
    C5_OUTILS.verifier('F : traces apres ROLLBACK', 'aucune', C5_OUTILS.traces_groupe(v_g, 'INSERT'));
    C5_OUTILS.verifier('F : places apres ROLLBACK', 'Angers 2/10, Laval 3/5, Le Mans 1/3', C5_OUTILS.places);
    C5_OUTILS.identique('F : tables apres ROLLBACK', v_avant, C5_OUTILS.contenu);
END;
/

PROMPT
PROMPT === H. Erreur pendant l'annulation metier du groupe de reference ===
DECLARE
    v_avant  VARCHAR2(32767) := C5_OUTILS.contenu;
    v_interm VARCHAR2(32767);
    v_code   NUMBER;

    -- Annulation commande par commande, comme le ferait une boucle applicative.
    PROCEDURE annuler_une_par_une IS
    BEGIN
        FOR c IN (SELECT id_commande FROM COMMANDE WHERE id_groupe = :groupe ORDER BY id_panier) LOOP
            UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_commande = c.id_commande;
        END LOOP;
    END;
BEGIN
    -- H1 : une seule instruction. Oracle l'annule en entier.
    C5_ERREUR.armer('UPDATE', 2);
    v_code := 0;
    BEGIN
        UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_groupe = :groupe AND statut = 'CONFIRMEE';
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    C5_OUTILS.verifier('H1 un seul UPDATE : code', '-20930', TO_CHAR(v_code));
    C5_OUTILS.identique('H1 un seul UPDATE : sans ROLLBACK', v_avant, C5_OUTILS.contenu);

    -- H2 : boucle SANS point de sauvegarde. Le risque : une annulation partielle.
    C5_ERREUR.armer('UPDATE', 2);
    v_code := 0;
    BEGIN
        annuler_une_par_une;
    EXCEPTION WHEN OTHERS THEN v_code := SQLCODE;
    END;
    C5_OUTILS.verifier('H2 boucle non protegee : code', '-20930', TO_CHAR(v_code));
    C5_OUTILS.verifier('H2 boucle non protegee : annulation PARTIELLE dans la transaction',
        '1 groupe : Angers 2 ANNULEE, Laval 3 CONFIRMEE, Le Mans 1 CONFIRMEE',
        C5_OUTILS.lignes_groupe(:groupe));
    ROLLBACK;
    C5_OUTILS.identique('H2 : apres ROLLBACK de l''appelant', v_avant, C5_OUTILS.contenu);

    -- H3 : meme boucle, protegee. L'operation anterieure de l'appelant est gardee.
    INSERT INTO COMMANDE (id_commande, id_client_source, id_panier, date_commande, nb_places, montant, statut)
    VALUES (9000000000201, 9000000000001, 9000000000002, TIMESTAMP '2030-05-01 09:00:00', 1, 12.5, 'CONFIRMEE');
    v_interm := C5_OUTILS.contenu;
    C5_ERREUR.armer('UPDATE', 2);
    v_code := 0;
    SAVEPOINT avant_annulation;
    BEGIN
        annuler_une_par_une;
    EXCEPTION
        WHEN OTHERS THEN
            v_code := SQLCODE;
            ROLLBACK TO SAVEPOINT avant_annulation;
    END;
    C5_OUTILS.verifier('H3 boucle protegee : code', '-20930', TO_CHAR(v_code));
    C5_OUTILS.verifier('H3 boucle protegee : groupe',
        '1 groupe : Angers 2 CONFIRMEE, Laval 3 CONFIRMEE, Le Mans 1 CONFIRMEE',
        C5_OUTILS.lignes_groupe(:groupe));
    C5_OUTILS.verifier('H3 boucle protegee : places', 'Angers 3/10, Laval 3/5, Le Mans 1/3', C5_OUTILS.places);
    C5_OUTILS.identique('H3 : tables et operation anterieure', v_interm, C5_OUTILS.contenu);
    ROLLBACK;
    C5_OUTILS.identique('H3 : apres ROLLBACK de l''appelant', v_avant, C5_OUTILS.contenu);
END;
/

PROMPT
PROMPT === G. Annulation metier reussie, dans une nouvelle transaction ===
DECLARE
    v_n NUMBER;
BEGIN
    -- Une seule instruction : tout ou rien, voir H1.
    UPDATE COMMANDE SET statut = 'ANNULEE' WHERE id_groupe = :groupe AND statut = 'CONFIRMEE';
    v_n := SQL%ROWCOUNT;
    C5_OUTILS.verifier('G : commandes annulees', '3', TO_CHAR(v_n));
    COMMIT;
    C5_OUTILS.verifier('G : places liberees', 'Angers 0/10, Laval 0/5, Le Mans 0/3', C5_OUTILS.places);
END;
/
EXEC C5_OUTILS.bilan('connexion 1 (A a H)')
