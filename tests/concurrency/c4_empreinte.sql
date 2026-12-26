-- c4_empreinte.sql - empreinte du schema du projet et de ses sur-reservations.
SET FEEDBACK OFF HEADING OFF LINESIZE 400 PAGESIZE 0 TRIMOUT ON TAB OFF
WHENEVER SQLERROR EXIT FAILURE
VARIABLE etat VARCHAR2(400)
@../validation/c1_c2_etat.sql etat
SELECT :etat || ' SURRES=' || COUNT(*) || '/' || SUM(exces) || '/' || SUM(ORA_HASH(id_panier || '|' || exces))
  FROM (SELECT p.id_panier, SUM(c.nb_places) - p.capacite AS exces
          FROM PANIER p JOIN COMMANDE c ON c.id_panier = p.id_panier
         WHERE c.statut = 'CONFIRMEE'
         GROUP BY p.id_panier, p.capacite
        HAVING SUM(c.nb_places) > p.capacite);
EXIT
