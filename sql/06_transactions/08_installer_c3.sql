/*
 * 08_installer_c3.sql  (Ahmed Moubarak LAHLYAL - membre C)
 * Installe C3, APRES 00_installer_c1_c2.sql. Peut etre relance.
 * A relancer si le trigger de Ruben est recree (sql/01_schema/).
 * Aucune donnee n'est modifiee.
 */
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT === Prerequis : C1-C2 installes, triggers actifs ===
@@05_verifier_c1_c2.sql
@@06_c3_trg_cmd_capacite.sql
@@07_verifier_c3.sql
