/*
 * 03_c2_pkg_commande_groupee_spec.sql - C2 : specification du package.
 */
PROMPT === C2 : specification du package ===

CREATE OR REPLACE PACKAGE PKG_COMMANDE_GROUPEE AS

    /*
     * Une ligne de demande. Le site n'est pas fourni : c'est celui du panier.
     * Champs en NUMBER sans precision pour refuser une valeur invalide au lieu
     * de l'arrondir en silence.
     *   montant       : NULL = nb_places * PANIER.prix_unitaire
     *   date_commande : NULL = LOCALTIMESTAMP (fuseau de la session)
     */
    TYPE t_ligne IS RECORD (
        id_client_source NUMBER,
        id_panier        NUMBER,
        nb_places        NUMBER,
        montant          NUMBER,
        date_commande    TIMESTAMP
    );
    TYPE t_lignes IS TABLE OF t_ligne;

    -- Refus emis par le package (ceux des triggers vont de -20001 a -20005).
    e_demande_vide        EXCEPTION;
    e_ligne_invalide      EXCEPTION;
    e_quantite_invalide   EXCEPTION;
    e_montant_invalide    EXCEPTION;
    e_client_inexistant   EXCEPTION;
    e_panier_inexistant   EXCEPTION;
    e_date_invalide       EXCEPTION;
    e_capacite_depassee   EXCEPTION;
    e_panier_verrouille   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_demande_vide,      -20100);
    PRAGMA EXCEPTION_INIT(e_ligne_invalide,    -20101);
    PRAGMA EXCEPTION_INIT(e_quantite_invalide, -20102);
    PRAGMA EXCEPTION_INIT(e_montant_invalide,  -20103);
    PRAGMA EXCEPTION_INIT(e_client_inexistant, -20104);
    PRAGMA EXCEPTION_INIT(e_panier_inexistant, -20105);
    PRAGMA EXCEPTION_INIT(e_date_invalide,     -20106);
    PRAGMA EXCEPTION_INIT(e_capacite_depassee, -20107);
    PRAGMA EXCEPTION_INIT(e_panier_verrouille, -20108);

    /*
     * Cree un groupe et une commande CONFIRMEE par ligne, ou rien.
     *
     * Contrat transactionnel :
     *   succes : p_id_groupe est renseigne ; l'APPELANT fait COMMIT ou ROLLBACK ;
     *   echec  : les effets de l'appel sont annules (ROLLBACK TO SAVEPOINT),
     *            les operations anterieures de l'appelant sont preservees et
     *            l'erreur est propagee.
     * La procedure ne fait ni COMMIT, ni ROLLBACK global, ni DDL.
     */
    PROCEDURE passer_commande(
        p_lignes    IN  t_lignes,
        p_id_groupe OUT GROUPE.id_groupe%TYPE
    );

END PKG_COMMANDE_GROUPEE;
/
SHOW ERRORS PACKAGE PKG_COMMANDE_GROUPEE
