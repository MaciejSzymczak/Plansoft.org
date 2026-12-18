-- =====================================================================
-- RollbackRES_PLA_HISTORY.sql
-- =====================================================================
-- 1. Restores the permissions taken away ("Odebranie (E)" in the history of permissions):
--    every resource / planner pair whose edit access (E) was deleted (RES_PLA_HISTORY.OPERATION = 'D',
--    ACCESS_TYPE = 'E') and which has NO row in its table now gets the edit access back.
--    Pairs which have a row now (e.g. given back later, or changed to read only - R) are left as they are.
--    Background: before version 2026-12-09 the window "Współdzielenie" (UFSharing) deleted all the permissions
--    of a record and inserted back only those visible to the user - the others were lost.
-- 2. Blocks taking permissions away from programs planowanie.exe older than 2026-12-14
--    (triggers on LEC_PLA, GRO_PLA, ROM_PLA, SUB_PLA, FOR_PLA, PER_PLA, ROL_PLA).
--
-- Run as PLANNER (SQL Developer: F5, or SQL*Plus).
-- Tables: LEC_PLA, GRO_PLA, ROM_PLA, SUB_PLA, FOR_PLA, PER_PLA, ROL_PLA (there is no single table RES_PLA -
-- RES_PLA_HISTORY.TABLE_NAME tells which one).
-- =====================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED

-- ---------------------------------------------------------------------
-- PART 1. Preview (read only): pairs to be restored, per table
-- ---------------------------------------------------------------------
SELECT h.table_name, COUNT(DISTINCT h.res_id || '-' || h.pla_id) AS pairs_revoked_E
FROM   res_pla_history h
WHERE  h.operation = 'D' AND h.access_type = 'E'
GROUP  BY h.table_name
ORDER  BY h.table_name;

-- ---------------------------------------------------------------------
-- PART 2. Restore the taken away edit access (E)
--   c_execute = 'N' - preview only: counts, nothing is changed (default)
--   c_execute = 'Y' - inserts the missing rows and commits
--   c_from / c_to   - optional: only the operations in these days (null = all the history)
-- Only records which still exist: a pair whose record (period, group, room, lecturer, subject, form, role) or
-- planner was deleted is NOT restored and not counted (checked explicitly - older databases may have no
-- foreign keys on these tables). Other errors of an insert are counted as "skipped".
-- The restored rows are written to RES_PLA_HISTORY as "Nadanie (E)" by the existing history triggers.
-- ---------------------------------------------------------------------
DECLARE
  c_execute CONSTANT VARCHAR2(1) := 'N';
  c_from    CONSTANT DATE := NULL;   -- e.g. DATE '2026-11-01'
  c_to      CONSTANT DATE := NULL;   -- e.g. DATE '2026-12-14' (inclusive)

  -- p_parent: the table of the records (ROL_PLA.ROL_ID - a role is a row of PLANNERS)
  PROCEDURE restore_table(p_table VARCHAR2, p_col VARCHAR2, p_seq VARCHAR2, p_parent VARCHAR2) IS
    cur     SYS_REFCURSOR;
    v_res   NUMBER;
    v_pla   NUMBER;
    n_found PLS_INTEGER := 0;
    n_ok    PLS_INTEGER := 0;
    n_skip  PLS_INTEGER := 0;
  BEGIN
    OPEN cur FOR
      'SELECT DISTINCT h.res_id, h.pla_id' ||
      '  FROM res_pla_history h' ||
      ' WHERE h.table_name = :t AND h.operation = ''D'' AND h.access_type = ''E''' ||
      '   AND (:f1 IS NULL OR h.last_update_date >= :f2)' ||
      '   AND (:t1 IS NULL OR h.last_update_date <  :t2 + 1)' ||
      '   AND NOT EXISTS (SELECT 1 FROM ' || p_table || ' x WHERE x.' || p_col || ' = h.res_id AND x.pla_id = h.pla_id)' ||
      '   AND EXISTS (SELECT 1 FROM ' || p_parent || ' r WHERE r.id = h.res_id)' ||   -- the record still exists
      '   AND EXISTS (SELECT 1 FROM planners p WHERE p.id = h.pla_id)'                -- the planner still exists
      USING p_table, c_from, c_from, c_to, c_to;
    LOOP
      FETCH cur INTO v_res, v_pla;
      EXIT WHEN cur%NOTFOUND;
      n_found := n_found + 1;
      IF c_execute = 'Y' THEN
        BEGIN
          EXECUTE IMMEDIATE
            'INSERT INTO ' || p_table || ' (id, ' || p_col || ', pla_id, access_type)' ||
            ' VALUES (' || p_seq || '.NEXTVAL, :r, :p, ''E'')'
            USING v_res, v_pla;
          n_ok := n_ok + 1;
        EXCEPTION
          WHEN OTHERS THEN n_skip := n_skip + 1;   -- e.g. the record deleted by someone in the meantime
        END;
      END IF;
    END LOOP;
    CLOSE cur;
    DBMS_OUTPUT.PUT_LINE(RPAD(p_table, 8) || ' to restore: ' || n_found ||
      CASE WHEN c_execute = 'Y' THEN ', restored: ' || n_ok || ', skipped: ' || n_skip END);
  END;
BEGIN
  DBMS_OUTPUT.PUT_LINE(CASE WHEN c_execute = 'Y' THEN 'RESTORE' ELSE 'PREVIEW (c_execute = N, nothing is changed)' END);
  restore_table('LEC_PLA', 'LEC_ID', 'LECPLA_SEQ', 'LECTURERS');
  restore_table('GRO_PLA', 'GRO_ID', 'GROPLA_SEQ', 'GROUPS');
  restore_table('ROM_PLA', 'ROM_ID', 'ROMPLA_SEQ', 'ROOMS');
  restore_table('SUB_PLA', 'SUB_ID', 'SUBPLA_SEQ', 'SUBJECTS');
  restore_table('FOR_PLA', 'FOR_ID', 'FORPLA_SEQ', 'FORMS');
  restore_table('PER_PLA', 'PER_ID', 'PERPLA_SEQ', 'PERIODS');
  restore_table('ROL_PLA', 'ROL_ID', 'ROLPLA_SEQ', 'PLANNERS');
  IF c_execute = 'Y' THEN COMMIT; ELSE ROLLBACK; END IF;
END;
/

-- ---------------------------------------------------------------------
-- PART 3. Block taking permissions away from planowanie.exe older than 2026-12-14
--   "Taking away" = deleting a row, or changing the edit access (E, empty = E) to read only.
--   planowanie.exe puts its version into the session right after logon:
--   MODULE = 'planowanie.exe', ACTION = 'ver=YYYY-MM-DD' (the same as planner_utils.min_app_version).
--   Blocked: planowanie.exe with an older version, and planowanie.exe without a version in ACTION
--   (versions before 2026-10 - they have the error of "Współdzielenie" too).
--   Not blocked: other programs (the web application, SQL Developer, jobs, integrations).
--   Note: in an old version this also blocks deleting a resource or a planner whose permission rows are
--   deleted with it - the user has to install the current version.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE res_pla_check_app_version (p_deleting BOOLEAN, p_old_access VARCHAR2, p_new_access VARCHAR2) IS
  c_min_version CONSTANT VARCHAR2(8) := '20261214';
  v_action  VARCHAR2(64) := SYS_CONTEXT('USERENV', 'ACTION');
  v_version VARCHAR2(8);
BEGIN
  -- only taking away: a delete, or the edit access changed to something else
  IF NOT (p_deleting OR (NVL(p_old_access, 'E') = 'E' AND NVL(p_new_access, 'E') <> 'E')) THEN
    RETURN;
  END IF;
  -- only planowanie.exe
  IF NVL(LOWER(SYS_CONTEXT('USERENV', 'MODULE')), '-') <> 'planowanie.exe' THEN
    RETURN;
  END IF;
  -- 'ver=2026-12-14' -> '20261214'
  IF v_action LIKE 'ver=%' THEN
    v_version := SUBSTR(REGEXP_REPLACE(v_action, '[^0-9]', ''), 1, 8);
    IF v_version >= c_min_version THEN
      RETURN;
    END IF;
  END IF;
  RAISE_APPLICATION_ERROR(-20015,
    'Odebranie uprawnienia nie jest możliwe w tej wersji programu Plansoft.org. ' ||
    'Zainstaluj wersję 2026-12-14 lub nowszą.');
END;
/

CREATE OR REPLACE TRIGGER LEC_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON LEC_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER GRO_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON GRO_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER ROM_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON ROM_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER SUB_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON SUB_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER FOR_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON FOR_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER PER_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON PER_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

CREATE OR REPLACE TRIGGER ROL_PLA_VER_TRG
BEFORE DELETE OR UPDATE OF access_type ON ROL_PLA
FOR EACH ROW
BEGIN
  res_pla_check_app_version(DELETING, :old.access_type, :new.access_type);
END;
/

-- public synonym for the new procedure (other users call PLANNER objects through public synonyms)
DECLARE
CURSOR TEMP
IS
select 'CREATE PUBLIC SYNONYM '||object_name||' FOR '||object_name S from sys.all_objects where owner = user and
OBJECT_TYPE NOT IN ('SYNONYM', 'INDEX', 'PACKAGE BODY') order by object_name;
BEGIN
FOR REC_TEMP IN TEMP
    LOOP
         BEGIN
            execute immediate REC_TEMP.S;
         EXCEPTION
         WHEN OTHERS THEN
            NULL;
         END;
    END LOOP;
END;
/
