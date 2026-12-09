--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.08', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.08 - database housekeeping for existing installations
-- =====================================================================
-- Same settings as sections 3-6 of ../install_step_1.sql (keep both in sync).
-- Oracle XE may use at most 12 GB. On one server the unified audit trail
-- alone grew to 3.3 GB in SYSAUX and the database stopped accepting data
-- (error 12954). This script:
--   3. sets cursor_sharing = FORCE
--   4. installs/repairs the daily job AUDIT_PURGE (the old procedure
--      PURGE_AUDIT_TRAIL failed every day and purged nothing); it now also
--      purges the event log and the history tables in USERS
--   5. switches off features that only fill SYSAUX, shortens the
--      scheduler log, switches the recycle bin off
--   6. switches off AWR/ASH for the whole instance (root container)
--
-- Everything runs as SYS (SYSDBA) connected to the pluggable database of
-- Plansoft.org (normally XEPDB1); section 6 switches to the root container
-- CDB$ROOT and back. Oracle 18c or later (container database).
--
-- Rules for UpdateDatabase.ps1: any "ORA-" text in the output stops the
-- update. The optional settings (sections 5 and 6 a) therefore catch their
-- own errors and only print a short note with the error number.
-- Safe to run more than once.
-- =====================================================================

CONNECT sys AS SYSDBA

-- ---------------------------------------------------------------------
-- 3. Database options (PDB)
-- ---------------------------------------------------------------------
-- Treat literals in SQL like bind variables: fewer statements to parse
-- and keep in memory (the application builds SQL with literals).
ALTER SYSTEM SET cursor_sharing = FORCE SCOPE=BOTH;

-- ---------------------------------------------------------------------
-- 4. Daily housekeeping job AUDIT_PURGE (owned by SYS)
-- ---------------------------------------------------------------------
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

-- (Re)create the job; the old one is dropped first.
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

-- ---------------------------------------------------------------------
-- 5. Switch off features that only consume space in SYSAUX (PDB)
--    Each step is optional: on error it prints a note and goes on.
-- ---------------------------------------------------------------------
DECLARE
  PROCEDURE step(p_name VARCHAR2, p_plsql VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_plsql;
    DBMS_OUTPUT.PUT_LINE('done:    ' || p_name);
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('skipped: ' || p_name || ' (error ' || SQLCODE || ')');
  END;
BEGIN
  -- 5a. Purge the whole unified audit trail now; the daily job keeps it small afterwards.
  step('5a unified audit trail purged',
       'BEGIN DBMS_AUDIT_MGMT.CLEAN_AUDIT_TRAIL(DBMS_AUDIT_MGMT.AUDIT_TRAIL_UNIFIED, FALSE); END;');

  -- 5b. Automatic SQL Tuning Set: Oracle silently records executed SQL into
  --     SYS_AUTO_STS (tables WRI$_SQLSET_*). Empty it and stop the capture.
  step('5b SYS_AUTO_STS emptied',
       'BEGIN DBMS_SQLSET.DELETE_SQLSET(sqlset_name => ''SYS_AUTO_STS'', sqlset_owner => ''SYS''); END;');
  step('5b Auto STS Capture Task disabled',
       'BEGIN DBMS_AUTO_TASK_ADMIN.DISABLE(''Auto STS Capture Task'', NULL, NULL); END;');

  -- 5c. Nightly advisors whose findings nobody reads. "auto optimizer stats
  --     collection" is deliberately kept: fresh statistics keep queries fast.
  step('5c sql tuning advisor disabled',
       'BEGIN DBMS_AUTO_TASK_ADMIN.DISABLE(''sql tuning advisor'', NULL, NULL); END;');
  step('5c auto space advisor disabled',
       'BEGIN DBMS_AUTO_TASK_ADMIN.DISABLE(''auto space advisor'', NULL, NULL); END;');

  -- 5d. Keep 1 day of OLD optimizer statistics (default 31). Oracle deletes
  --     older history automatically. Current statistics are not affected.
  step('5d statistics history retention 1 day',
       'BEGIN DBMS_STATS.ALTER_STATS_HISTORY_RETENTION(1); END;');

  -- 5e. AWR snapshots (performance history in SYSAUX). Section 6 switches
  --     AWR off; these limits only matter if it is ever switched on again.
  step('5e AWR limited (60 min, top 30 SQL, 8 days)',
       'BEGIN DBMS_WORKLOAD_REPOSITORY.MODIFY_SNAPSHOT_SETTINGS(retention => 11520, interval => 60, topnsql => 30); END;');
  step('5e AWR baseline window 5 days',
       'BEGIN DBMS_WORKLOAD_REPOSITORY.MODIFY_BASELINE_WINDOW_SIZE(window_size => 5); END;');
  step('5e old AWR snapshots dropped',
       'BEGIN DBMS_WORKLOAD_REPOSITORY.DROP_SNAPSHOT_RANGE(low_snap_id => 1, high_snap_id => 999999999); END;');
  step('5e AWR autoflush of this PDB off',
       'ALTER SYSTEM SET awr_pdb_autoflush_enabled = FALSE');

  -- 5f. Scheduler log: Oracle keeps a row for every run of every job (default
  --     30 days); keep 7 days. WAITING_TASKS_PROCESSOR_TASK runs every 5
  --     minutes - its runs are not logged at all any more.
  step('5f scheduler log kept 7 days',
       'BEGIN DBMS_SCHEDULER.SET_SCHEDULER_ATTRIBUTE(''log_history'', ''7''); END;');
  step('5f logging of WAITING_TASKS_PROCESSOR_TASK off',
       'BEGIN DBMS_SCHEDULER.SET_ATTRIBUTE(''PLANNER.WAITING_TASKS_PROCESSOR_TASK'', ''logging_level'', DBMS_SCHEDULER.LOGGING_OFF); END;');

  -- 5g. Recycle bin off: a dropped table frees its space at once (the price:
  --     FLASHBACK TABLE ... TO BEFORE DROP is no longer possible). DEFERRED =
  --     applies to new sessions. Then empty the recycle bin.
  step('5g recycle bin off',
       'ALTER SYSTEM SET recyclebin = OFF DEFERRED');
  step('5g recycle bin emptied',
       'PURGE DBA_RECYCLEBIN');
END;
/

-- ---------------------------------------------------------------------
-- 6. Instance-wide: no AWR snapshots, no ASH sampling, no ADDM.
--    This parameter can only be changed in the root container, so the
--    session switches to CDB$ROOT and back to the original container.
--    The original container name is kept in the SQL*Plus variable
--    orig_con. A substitution variable must not be the FIRST word of a
--    line (SQL*Plus recognises the command before substituting), so it is
--    only used inside the ALTER SESSION statement.
--    Oracle XE 18c/21c is always a container database (CDB).
-- ---------------------------------------------------------------------
SET DEFINE ON
SET VERIFY OFF
COLUMN orig_con NEW_VALUE orig_con NOPRINT
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS orig_con FROM dual;
COMMIT;
ALTER SESSION SET CONTAINER = CDB$ROOT;
BEGIN
  EXECUTE IMMEDIATE 'ALTER SYSTEM SET control_management_pack_access = ''NONE'' SCOPE=BOTH';
  DBMS_OUTPUT.PUT_LINE('done:    6 control_management_pack_access = NONE');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('skipped: 6 control_management_pack_access (error ' || SQLCODE || ')');
END;
/
ALTER SESSION SET CONTAINER = &orig_con;
SET DEFINE OFF
