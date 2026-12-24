/*
 * a6_droits_mesure.sql  (Ahmed Moubarak LAHLYAL)
 * Droits de lecture necessaires pour MESURER (plans reels, statistiques de session).
 * A lancer par un administrateur, dans une base d'essai seulement :
 *   @a6_droits_mesure.sql <SCHEMA>
 * Inutile pour creer, consulter ou actualiser MV_CA_SITE_MOIS. Aucun droit sur la vue.
 */
SET VERIFY OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
GRANT SELECT ON SYS.V_$SESSION TO &1;
GRANT SELECT ON SYS.V_$SQL TO &1;
GRANT SELECT ON SYS.V_$SQL_PLAN TO &1;
GRANT SELECT ON SYS.V_$SQL_PLAN_STATISTICS_ALL TO &1;
GRANT SELECT ON SYS.V_$MYSTAT TO &1;
GRANT SELECT ON SYS.V_$STATNAME TO &1;
