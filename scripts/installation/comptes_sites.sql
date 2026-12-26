/*
 * comptes_sites.sql - PROPRIETAIRE : sites autorises de chaque compte metier.
 * Agents : leur site. Operateur et analyste : tous les sites. Auditeur : aucun, il
 * ne lit que le journal. Peut etre relance : n'ajoute que les lignes absentes.
 */
SET SERVEROUTPUT ON FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
BEGIN
    INSERT INTO COMPTE_SITE (compte, id_site)
    SELECT c.compte, s.id_site
      FROM (SELECT 'AGENT_ANGERS' AS compte, 'Angers' AS ville FROM DUAL
            UNION ALL SELECT 'AGENT_LAVAL', 'Laval' FROM DUAL
            UNION ALL SELECT 'AGENT_LE_MANS', 'Le Mans' FROM DUAL
            UNION ALL SELECT 'OPERATEUR_COOP', NULL FROM DUAL
            UNION ALL SELECT 'ANALYSTE_COOP', NULL FROM DUAL) c
      JOIN SITE s ON c.ville IS NULL OR s.ville = c.ville
     WHERE NOT EXISTS (SELECT 1 FROM COMPTE_SITE x WHERE x.compte = c.compte AND x.id_site = s.id_site);
    DBMS_OUTPUT.PUT_LINE(SQL%ROWCOUNT || ' ligne(s) ajoutee(s) dans COMPTE_SITE');
    COMMIT;
    FOR r IN (SELECT a.compte, LISTAGG(s.ville, ', ') WITHIN GROUP (ORDER BY s.id_site) AS villes
                FROM COMPTE_SITE a JOIN SITE s ON s.id_site = a.id_site GROUP BY a.compte ORDER BY a.compte) LOOP
        DBMS_OUTPUT.PUT_LINE(RPAD(r.compte, 18) || r.villes);
    END LOOP;
END;
/
EXIT
