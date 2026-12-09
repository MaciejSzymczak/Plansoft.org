-- =====================================================================
-- install_step_1.sql  -  Plansoft.org server installation, STEP 1
-- =====================================================================
--
-- WHO / WHERE
--   Run the whole script as SYS (SYSDBA) connected to the pluggable
--   database XEPDB1. Do NOT connect as PLANNER and do NOT connect to
--   the root container (service XE): the script switches to the root
--   container by itself for the one setting that must be made there
--   (section 6) and switches back.
--
--   Oracle 21c XE has two "containers":
--     CDB$ROOT - the root container: Oracle's own dictionary and
--                instance-wide settings (memory, management packs).
--     XEPDB1   - the pluggable database where Plansoft.org lives
--                (user PLANNER, its tables, jobs, audit trail).
--
-- HOW TO RUN (PowerShell, from this folder)
--   sqlplus "sys/<sys_password>@127.0.0.1:1521/XEPDB1 as sysdba" "@install_step_1.sql"
--   (keep the quotes - in PowerShell an unquoted @ has a special meaning)
--   A log is written to install_step_1.log in the current folder.
--   It can also be run in SQL Developer (F5) as SYS connected to XEPDB1.
--
-- WHAT IT DOES
--   1. (Re)creates the application user PLANNER and the role PLA_PERMISSION
--   2. Gives PLANNER access to some SYS objects it needs
--   3. Sets database options used by Plansoft.org
--   4. Installs a daily housekeeping job (purges old audit records, the
--      application event log and old rows of the history tables)
--   5. Switches off background features that only eat disk space in
--      SYSAUX (Oracle XE is limited to 12 GB): auditing leftovers,
--      automatic SQL tuning sets, advisors, AWR, statistics history,
--      scheduler log, recycle bin
--   6. Switches off AWR/ASH for the whole instance (root container)
--
--   !!! WARNING: section 1 DROPS the user PLANNER with ALL its data.
--   !!! Run this script only on a new installation, never on a server
--   !!! with production data.
--
--   Sections 3-6 are safe to re-run on an existing database. Existing
--   installations get them through updates/2026.12.08.sql (UpdateDatabase.ps1).
--   Keep sections 3-6 and updates/2026.12.08.sql in sync.
-- =====================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET ECHO OFF
SET FEEDBACK ON
SPOOL install_step_1.log

-- ---------------------------------------------------------------------
-- SECTION 0. Safety check: must be SYS in XEPDB1, otherwise stop.
-- ---------------------------------------------------------------------
WHENEVER SQLERROR EXIT FAILURE
BEGIN
  IF USER <> 'SYS' OR SYS_CONTEXT('USERENV','CON_NAME') <> 'XEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20000, 'Connected as ' || USER || ' to '
      || SYS_CONTEXT('USERENV','CON_NAME')
      || '. Connect as SYS (SYSDBA) to XEPDB1 and run again.');
  END IF;
END;
/

-- =====================================================================
-- SECTION 1. Application user PLANNER and role PLA_PERMISSION
--            run as: SYS @ XEPDB1
-- =====================================================================
PROMPT
PROMPT ===== 1. User PLANNER and role PLA_PERMISSION =====

-- Drop the old user. "User does not exist" (ORA-01918) is fine on a new
-- installation; any other error (e.g. PLANNER still connected, ORA-01940)
-- stops the script, so we never continue with half-dropped old data.
BEGIN
  EXECUTE IMMEDIATE 'DROP USER planner CASCADE';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE <> -1918 THEN RAISE; END IF;
END;
/

-- Drop the old role. "Role does not exist" (ORA-01919) is fine.
BEGIN
  EXECUTE IMMEDIATE 'DROP ROLE pla_permission';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE <> -1919 THEN RAISE; END IF;
END;
/
WHENEVER SQLERROR CONTINUE

CREATE USER planner IDENTIFIED BY planner
  DEFAULT TABLESPACE users
  TEMPORARY TABLESPACE temp
  QUOTA UNLIMITED ON users;
GRANT dba TO planner;

-- Password-protected role used by Planowanie.exe for planners' accounts.
CREATE ROLE pla_permission IDENTIFIED BY XXXALABAMA;
GRANT delete any table     TO pla_permission;
GRANT execute any library  TO pla_permission;
GRANT execute any procedure TO pla_permission;
GRANT execute any type     TO pla_permission;
GRANT insert any table     TO pla_permission;
GRANT select any sequence  TO pla_permission;
GRANT select any table     TO pla_permission;
GRANT lock any table       TO pla_permission;
GRANT update any table     TO pla_permission;
GRANT create user          TO pla_permission;
GRANT alter user           TO pla_permission;
GRANT drop user            TO pla_permission;
GRANT connect              TO pla_permission WITH ADMIN OPTION;
GRANT resource             TO pla_permission;
GRANT dba                  TO pla_permission;
GRANT pla_permission       TO planner WITH ADMIN OPTION;
-- The role is not active at login; the application enables it with its password.
ALTER USER planner DEFAULT ROLE ALL EXCEPT pla_permission;

-- Passwords never expire (otherwise users get locked out after 180 days).
ALTER PROFILE default LIMIT PASSWORD_REUSE_TIME UNLIMITED;
ALTER PROFILE default LIMIT PASSWORD_LIFE_TIME  UNLIMITED;

-- =====================================================================
-- SECTION 2. SYS objects PLANNER needs
--            run as: SYS @ XEPDB1 (objects are created FOR planner)
-- =====================================================================
PROMPT
PROMPT ===== 2. Grants and objects for PLANNER =====

GRANT SELECT  ON sys.cdef$       TO planner;
GRANT SELECT  ON sys.con$        TO planner;
GRANT SELECT  ON sys.obj$        TO planner;
GRANT SELECT  ON sys.user$       TO planner;
GRANT SELECT  ON sys.gv_$session TO planner;
GRANT SELECT  ON sys.v_$session  TO planner;
GRANT SELECT  ON sys.gv_$lock    TO planner;
GRANT EXECUTE ON sys.dbms_crypto TO planner;
GRANT EXECUTE ON sys.dbms_lock   TO planner;
GRANT ALTER SYSTEM TO planner;

-- Lock views used by the application to show who blocks whom.
CREATE OR REPLACE VIEW sys.v_locked_object_ext AS SELECT * FROM v$locked_object;
GRANT SELECT ON sys.v_locked_object_ext TO planner;
CREATE OR REPLACE VIEW sys.v_lock_ext AS SELECT * FROM v$lock;
GRANT SELECT ON sys.v_lock_ext TO planner;

-- Collection type used by package PLANNER_UTILS. It must live in the
-- PLANNER schema (not SYS), so the schema name is given explicitly.
-- Created before the import (step 2) so imported packages compile.
CREATE OR REPLACE TYPE planner.t_number_list IS TABLE OF NUMBER;
/

-- =====================================================================
-- SECTION 3. Database options for Plansoft.org
--            run as: SYS @ XEPDB1   (safe to re-run)
-- =====================================================================
PROMPT
PROMPT ===== 3. Database options =====

-- Treat literal values in SQL like bind variables: far fewer different
-- statements to parse and keep in memory (the application builds SQL
-- with literals).
ALTER SYSTEM SET cursor_sharing = FORCE SCOPE=BOTH;

-- =====================================================================
-- SECTION 4. Daily housekeeping job AUDIT_PURGE
--            run as: SYS @ XEPDB1   (safe to re-run)
--            procedure and job are owned by SYS
-- =====================================================================
PROMPT
PROMPT ===== 4. Housekeeping procedure and daily job =====

-- Deletes old records (retention in brackets):
--   SYS.AUD$                      old-style audit trail      (DAYS parameter = 31)
--   unified audit trail (AUDSYS)  new-style audit, SYSAUX    (DAYS parameter = 31)
--   PLANNER.CLASSES_HISTORY       history of classes         (DAYS parameter = 31)
--   PLANNER.XXMSZTOOLS_EVENTLOG   application event log      (90 days; log-in/log-out
--                                 entries PLANOWANIE.SESSION 365 days)
--   PLANNER.RES_PLA_HISTORY       history of permissions     (365 days)
--   PLANNER.LECTURERS_HISTORY, GRO_CLA_HISTORY, LEC_CLA_HISTORY,
--   ROM_CLA_HISTORY, FORMS_HISTORY  history of changes       (365 days)
-- Rows are deleted in chunks of 10 000 with a COMMIT after each chunk, so
-- the undo tablespace does not grow even when there is a large backlog
-- (max 2 000 000 rows per table per run; the rest goes next night).
-- A table or column that does not exist (e.g. before the import in step 2,
-- or an older schema) is skipped.
CREATE OR REPLACE PROCEDURE purge_audit_trail (days IN NUMBER) AS
  purge_date DATE := TRUNC(SYSDATE - days);
  purge_ts   TIMESTAMP;

  PROCEDURE purge_table(p_delete VARCHAR2, p_before DATE) IS
    chunks PLS_INTEGER := 0;
  BEGIN
    LOOP
      EXECUTE IMMEDIATE p_delete || ' AND ROWNUM <= 10000' USING p_before;
      EXIT WHEN SQL%ROWCOUNT = 0;
      COMMIT;
      chunks := chunks + 1;
      EXIT WHEN chunks >= 200;
    END LOOP;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      -- -942 table does not exist, -904 column does not exist
      IF SQLCODE NOT IN (-942, -904) THEN RAISE; END IF;
  END;
BEGIN
  -- old-style audit trail
  purge_table('DELETE FROM sys.aud$ WHERE ntimestamp# < :d', purge_date);

  -- unified audit trail. Oracle expects the cut-off time in UTC.
  SELECT SYS_EXTRACT_UTC(SYSTIMESTAMP) - NUMTODSINTERVAL(days, 'DAY')
  INTO   purge_ts FROM dual;
  DBMS_AUDIT_MGMT.SET_LAST_ARCHIVE_TIMESTAMP(
    audit_trail_type  => DBMS_AUDIT_MGMT.AUDIT_TRAIL_UNIFIED,
    last_archive_time => purge_ts);
  DBMS_AUDIT_MGMT.CLEAN_AUDIT_TRAIL(
    audit_trail_type        => DBMS_AUDIT_MGMT.AUDIT_TRAIL_UNIFIED,
    use_last_arch_timestamp => TRUE);

  -- application data (tablespace USERS)
  purge_table('DELETE FROM planner.classes_history WHERE effective_end_date < :d', purge_date);
  purge_table('DELETE FROM planner.xxmsztools_eventlog WHERE created < :d'
              || ' AND NVL(module_name, ''-'') <> ''PLANOWANIE.SESSION''', TRUNC(SYSDATE) - 90);
  purge_table('DELETE FROM planner.xxmsztools_eventlog WHERE created < :d'
              || ' AND module_name = ''PLANOWANIE.SESSION''', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.res_pla_history WHERE last_update_date < :d', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.lecturers_history WHERE effective_end_date < :d', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.gro_cla_history WHERE effective_end_date < :d', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.lec_cla_history WHERE effective_end_date < :d', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.rom_cla_history WHERE effective_end_date < :d', TRUNC(SYSDATE) - 365);
  purge_table('DELETE FROM planner.forms_history WHERE effective_end_date < :d', TRUNC(SYSDATE) - 365);
END;
/

-- (Re)create the job: drop the old one first so the script can be re-run.
BEGIN
  BEGIN
    DBMS_SCHEDULER.DROP_JOB('AUDIT_PURGE');
  EXCEPTION
    WHEN OTHERS THEN NULL;   -- job did not exist
  END;
  DBMS_SCHEDULER.CREATE_JOB(
    job_name        => 'AUDIT_PURGE',
    job_type        => 'PLSQL_BLOCK',
    job_action      => 'begin purge_audit_trail(31); end;',
    repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0',
    enabled         => TRUE,
    comments        => 'Plansoft.org: purge audit trails, event log and history tables');
END;
/
-- Check later:  SELECT log_date, status, additional_info
--               FROM dba_scheduler_job_run_details
--               WHERE job_name = 'AUDIT_PURGE' ORDER BY log_date DESC;

-- =====================================================================
-- SECTION 5. Switch off features that only consume space in SYSAUX
--            run as: SYS @ XEPDB1   (safe to re-run)
--            Each block reports its own error and the script goes on.
-- =====================================================================
PROMPT
PROMPT ===== 5. Switching off space-consuming features (XEPDB1) =====

-- 5a. Purge the whole unified audit trail now (the daily job keeps it small
--     afterwards). Audit records are only needed for security reviews.
BEGIN
  DBMS_AUDIT_MGMT.CLEAN_AUDIT_TRAIL(
    audit_trail_type        => DBMS_AUDIT_MGMT.AUDIT_TRAIL_UNIFIED,
    use_last_arch_timestamp => FALSE);
  DBMS_OUTPUT.PUT_LINE('5a. Unified audit trail purged.');
END;
/

-- 5b. Automatic SQL Tuning Set: Oracle silently records executed SQL into
--     SYS_AUTO_STS (tables WRI$_SQLSET_*). Empty it and stop the capture.
BEGIN
  DBMS_SQLSET.DELETE_SQLSET(sqlset_name => 'SYS_AUTO_STS', sqlset_owner => 'SYS');
  DBMS_OUTPUT.PUT_LINE('5b. SYS_AUTO_STS emptied.');
END;
/
BEGIN
  DBMS_AUTO_TASK_ADMIN.DISABLE(client_name => 'Auto STS Capture Task',
                               operation   => NULL,
                               window_name => NULL);
  DBMS_OUTPUT.PUT_LINE('5b. Auto STS Capture Task disabled.');
END;
/

-- 5c. Nightly advisors that store their findings in SYSAUX and that nobody
--     reads. "auto optimizer stats collection" is deliberately kept: fresh
--     optimizer statistics are what keeps the queries fast.
BEGIN
  DBMS_AUTO_TASK_ADMIN.DISABLE('sql tuning advisor', NULL, NULL);
  DBMS_AUTO_TASK_ADMIN.DISABLE('auto space advisor', NULL, NULL);
  DBMS_OUTPUT.PUT_LINE('5c. SQL tuning advisor and space advisor disabled.');
END;
/

-- 5d. Optimizer statistics history: Oracle keeps old versions of table
--     statistics (default 31 days) so they can be restored. Keep 1 day;
--     the background process MMON deletes older history automatically.
--     Current statistics are NOT affected.
BEGIN
  DBMS_STATS.ALTER_STATS_HISTORY_RETENTION(1);
  DBMS_OUTPUT.PUT_LINE('5d. Statistics history retention set to 1 day.');
END;
/

-- 5e. AWR (Automatic Workload Repository) = hourly performance snapshots
--     stored in SYSAUX. Section 6 switches AWR off completely; these
--     settings only limit it in case it is ever switched on again:
--     snapshot every 60 min, top 30 SQL, keep 8 days, drop old snapshots.
BEGIN
  DBMS_WORKLOAD_REPOSITORY.MODIFY_SNAPSHOT_SETTINGS(
    retention => 11520,   -- minutes = 8 days
    interval  => 60,      -- minutes
    topnsql   => 30);
  DBMS_WORKLOAD_REPOSITORY.MODIFY_BASELINE_WINDOW_SIZE(window_size => 5);  -- days, must be <= retention
  DBMS_OUTPUT.PUT_LINE('5e. AWR limited.');
END;
/
BEGIN
  DBMS_WORKLOAD_REPOSITORY.DROP_SNAPSHOT_RANGE(low_snap_id => 1, high_snap_id => 999999999);
  DBMS_OUTPUT.PUT_LINE('5e. Old AWR snapshots dropped.');
END;
/

-- No automatic AWR snapshots for this pluggable database.
ALTER SYSTEM SET awr_pdb_autoflush_enabled = FALSE;

-- 5f. Scheduler log: Oracle keeps a row for every run of every job
--     (default 30 days). Keep 7 days. The job WAITING_TASKS_PROCESSOR_TASK
--     runs every 5 minutes; its logging is switched off in install_step_3.sql,
--     because that job is created there (after the import).
BEGIN
  DBMS_SCHEDULER.SET_SCHEDULER_ATTRIBUTE('log_history', '7');
  DBMS_OUTPUT.PUT_LINE('5f. Scheduler log kept 7 days.');
END;
/

-- 5g. Recycle bin off: a dropped table frees its space at once instead of
--     staying in the recycle bin (the price: FLASHBACK TABLE ... TO BEFORE
--     DROP is no longer possible). DEFERRED = applies to new sessions.
--     Then empty the recycle bin.
ALTER SYSTEM SET recyclebin = OFF DEFERRED;
PURGE DBA_RECYCLEBIN;

-- =====================================================================
-- SECTION 6. Instance-wide setting - must be made in the ROOT container
--            run as: SYS @ CDB$ROOT  (the script switches there and back)
-- =====================================================================
PROMPT
PROMPT ===== 6. Switching off AWR/ASH for the whole instance (CDB$ROOT) =====

-- NONE = no Diagnostic/Tuning pack features: no AWR snapshots, no ASH
-- session sampling, no ADDM. Less background work and no growth of SYSAUX.
COMMIT;   -- a container switch is refused while a transaction is open
ALTER SESSION SET CONTAINER = CDB$ROOT;
ALTER SYSTEM SET control_management_pack_access = 'NONE' SCOPE=BOTH;
ALTER SESSION SET CONTAINER = XEPDB1;

-- ---------------------------------------------------------------------
PROMPT
PROMPT ===== install_step_1.sql finished - check install_step_1.log for errors =====
PROMPT Next: STEP 2 - import schema.dmp as PLANNER (see install.txt)
SPOOL OFF
EXIT
