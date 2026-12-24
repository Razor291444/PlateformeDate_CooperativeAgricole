-- c8_empreinte.sql - PROPRIETAIRE : donnees, sur-reservations, sites et droits.
SET FEEDBACK OFF HEADING OFF LINESIZE 500 PAGESIZE 0 TRIMOUT ON TAB OFF
WHENEVER SQLERROR EXIT FAILURE
VARIABLE etat VARCHAR2(400)
@../validation/c1_c2_etat.sql etat
SELECT :etat || ' SURRES=' || COUNT(*) || '/' || SUM(exces) || '/' || SUM(ORA_HASH(id_panier || '|' || exces))
    || ' COMPTE_SITE=' || MAX((SELECT COUNT(*) || '/' || SUM(ORA_HASH(compte || id_site)) FROM COMPTE_SITE))
    || ' DROITS=' || MAX((SELECT COUNT(*) FROM USER_TAB_PRIVS_MADE))
    || ' OBJETS=' || MAX((SELECT COUNT(*) FROM USER_OBJECTS WHERE status = 'VALID' AND object_type <> 'MATERIALIZED VIEW'))
  FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
          FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
         WHERE c.statut = 'CONFIRMEE'
         GROUP BY p.id_panier, p.capacite
        HAVING SUM(c.nb_places) > p.capacite);
EXIT
