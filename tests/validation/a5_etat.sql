/*
 * a5_etat.sql  (Ahmed Moubarak LAHLYAL) : empreinte des six tables et des objets du
 * projet, hors objets A5. Lecture seule. Comparee avant et apres la demonstration.
 */
SET SERVEROUTPUT ON FORMAT WRAPPED TAB OFF FEEDBACK OFF LINESIZE 200
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
DECLARE
    n NUMBER; h NUMBER;
    PROCEDURE ligne(p_nom VARCHAR2) IS
    BEGIN DBMS_OUTPUT.PUT_LINE(RPAD(p_nom, 16) || LPAD(n, 8) || '  empreinte ' || h); END;
BEGIN
    SELECT COUNT(*), SUM(ORA_HASH(id_site||'|'||nom||'|'||ville||'|'||role)) INTO n, h FROM SITE; ligne('SITE');
    SELECT COUNT(*), SUM(ORA_HASH(id_personne||'|'||courriel_normalise||'|'||id_personne_parrain)) INTO n, h FROM PERSONNE; ligne('PERSONNE');
    SELECT COUNT(*), SUM(ORA_HASH(id_client_source||'|'||id_site_origine||'|'||id_personne||'|'||nom_source||'|'||prenom_source||'|'||email_source
           ||'|'||telephone_source||'|'||ville_source||'|'||TO_CHAR(date_inscription_source, 'YYYYMMDDHH24MISSFF'))) INTO n, h FROM CLIENT_SOURCE; ligne('CLIENT_SOURCE');
    SELECT COUNT(*), SUM(ORA_HASH(id_panier||'|'||id_site||'|'||libelle||'|'||categorie||'|'||TO_CHAR(debut, 'YYYYMMDDHH24MISSFF')||'|'||duree_minutes
           ||'|'||capacite||'|'||prix_unitaire)) INTO n, h FROM PANIER; ligne('PANIER');
    SELECT COUNT(*), SUM(ORA_HASH(id_groupe)) INTO n, h FROM GROUPE; ligne('GROUPE');
    SELECT COUNT(*), SUM(ORA_HASH(id_commande||'|'||id_client_source||'|'||id_panier||'|'||id_groupe||'|'||TO_CHAR(date_commande, 'YYYYMMDDHH24MISSFF')
           ||'|'||nb_places||'|'||montant||'|'||statut)) INTO n, h FROM COMMANDE; ligne('COMMANDE');
    SELECT COUNT(*), NULL INTO n, h FROM (SELECT p.id_panier FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
           WHERE c.statut = 'CONFIRMEE' GROUP BY p.id_panier, p.capacite HAVING SUM(c.nb_places) > p.capacite); ligne('Sur-reserves');
    SELECT COUNT(*), SUM(ORA_HASH(object_type||'|'||object_name||'|'||status)) INTO n, h FROM USER_OBJECTS
     WHERE object_name NOT LIKE 'A5\_%' ESCAPE '\' AND object_name NOT LIKE 'V\_A5\_%' ESCAPE '\' AND object_type NOT LIKE 'LOB%'; ligne('Objets');
    SELECT COUNT(*), SUM(ORA_HASH(trigger_name||'|'||status)) INTO n, h FROM USER_TRIGGERS; ligne('Triggers');
END;
/
