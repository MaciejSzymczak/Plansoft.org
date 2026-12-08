-- move_sysaux_segments.sql
-- Relocates SYSAUX segments that sit above (used + 1 GB) lower in the file,
-- so that shrink_datafiles.sql can then cut the end of SYSAUX01.DBF.
-- SQL Developer: connect as SYS (SYSDBA) to XEPDB1, paste, press F5.
--
-- c_do = 'N' -> preview: only prints the statements
-- c_do = 'Y' -> executes them (BACKUP FIRST, run when nobody works on the DB)
--
-- Order: tables / LOBs first, then indexes, then rebuild every index
-- in SYSAUX left UNUSABLE by a table move. A failing statement is
-- reported and skipped; nothing else is affected.
SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
  c_do       CONSTANT VARCHAR2(1) := 'N';
  v_bs       NUMBER;
  v_used_mb  NUMBER;
  v_target   NUMBER;   -- in blocks
  v_ok       NUMBER := 0;
  v_fail     NUMBER := 0;
  v_tab      VARCHAR2(128);
  v_col      VARCHAR2(4000);
  v_itype    VARCHAR2(30);

  PROCEDURE run(p_sql VARCHAR2) IS
  BEGIN
    IF c_do = 'Y' THEN
      BEGIN
        EXECUTE IMMEDIATE p_sql;
        v_ok := v_ok + 1;
        DBMS_OUTPUT.PUT_LINE('OK    ' || p_sql);
      EXCEPTION WHEN OTHERS THEN
        v_fail := v_fail + 1;
        DBMS_OUTPUT.PUT_LINE('FAIL  ' || p_sql || '  -> ' || SQLERRM);
      END;
    ELSE
      v_ok := v_ok + 1;
      DBMS_OUTPUT.PUT_LINE('PLAN  ' || p_sql);
    END IF;
  END;

  FUNCTION q(p VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    RETURN '"' || p || '"';
  END;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'XEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Connected to '
      || SYS_CONTEXT('USERENV','CON_NAME') || ', expected XEPDB1. Nothing done.');
  END IF;

  SELECT block_size INTO v_bs FROM dba_tablespaces WHERE tablespace_name = 'SYSAUX';
  SELECT CEIL(SUM(bytes)/1024/1024) INTO v_used_mb
  FROM   dba_segments WHERE tablespace_name = 'SYSAUX';
  v_target := (v_used_mb + 1024) * 1024 * 1024 / v_bs;
  DBMS_OUTPUT.PUT_LINE('SYSAUX used ' || v_used_mb || ' MB; moving segments above '
    || (v_used_mb + 1024) || ' MB   (mode ' || c_do || ')');
  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

  FOR s IN (
    SELECT owner, segment_name, partition_name, segment_type,
           MAX(block_id + blocks) AS top_blk
    FROM   dba_extents
    WHERE  tablespace_name = 'SYSAUX'
    GROUP  BY owner, segment_name, partition_name, segment_type
    HAVING MAX(block_id + blocks) > v_target
    ORDER  BY CASE WHEN segment_type LIKE 'INDEX%' OR segment_type = 'LOBINDEX'
                   THEN 2 ELSE 1 END,
              top_blk DESC
  ) LOOP
    IF s.segment_type = 'TABLE' THEN
      run('ALTER TABLE ' || q(s.owner) || '.' || q(s.segment_name) || ' MOVE');

    ELSIF s.segment_type = 'TABLE PARTITION' THEN
      run('ALTER TABLE ' || q(s.owner) || '.' || q(s.segment_name)
          || ' MOVE PARTITION ' || q(s.partition_name));

    ELSIF s.segment_type = 'TABLE SUBPARTITION' THEN
      run('ALTER TABLE ' || q(s.owner) || '.' || q(s.segment_name)
          || ' MOVE SUBPARTITION ' || q(s.partition_name));

    ELSIF s.segment_type = 'LOBSEGMENT' THEN
      BEGIN
        SELECT table_name, column_name INTO v_tab, v_col
        FROM   dba_lobs WHERE owner = s.owner AND segment_name = s.segment_name;
        run('ALTER TABLE ' || q(s.owner) || '.' || q(v_tab) || ' MOVE LOB(' || v_col
            || ') STORE AS (TABLESPACE SYSAUX)');
      EXCEPTION WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('SKIP  LOB ' || s.owner || '.' || s.segment_name
          || ' (not found in DBA_LOBS)');
      END;

    ELSIF s.segment_type = 'INDEX' THEN
      SELECT index_type, table_name INTO v_itype, v_tab
      FROM   dba_indexes WHERE owner = s.owner AND index_name = s.segment_name;
      IF v_itype = 'IOT - TOP' THEN
        run('ALTER TABLE ' || q(s.owner) || '.' || q(v_tab) || ' MOVE');
      ELSE
        run('ALTER INDEX ' || q(s.owner) || '.' || q(s.segment_name) || ' REBUILD');
      END IF;

    ELSIF s.segment_type = 'INDEX PARTITION' THEN
      run('ALTER INDEX ' || q(s.owner) || '.' || q(s.segment_name)
          || ' REBUILD PARTITION ' || q(s.partition_name));

    ELSIF s.segment_type = 'INDEX SUBPARTITION' THEN
      run('ALTER INDEX ' || q(s.owner) || '.' || q(s.segment_name)
          || ' REBUILD SUBPARTITION ' || q(s.partition_name));

    ELSIF s.segment_type = 'LOBINDEX' THEN
      NULL;  -- moves together with its LOB segment

    ELSE
      DBMS_OUTPUT.PUT_LINE('SKIP  ' || s.segment_type || ' ' || s.owner || '.'
        || s.segment_name || ' ' || s.partition_name || ' (type not handled)');
    END IF;
  END LOOP;

  -- table moves leave their indexes UNUSABLE: rebuild all of them
  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  IF c_do = 'Y' THEN
    FOR i IN (SELECT owner, index_name FROM dba_indexes
              WHERE  status = 'UNUSABLE' AND tablespace_name = 'SYSAUX') LOOP
      run('ALTER INDEX ' || q(i.owner) || '.' || q(i.index_name) || ' REBUILD');
    END LOOP;
    FOR i IN (SELECT index_owner, index_name, partition_name FROM dba_ind_partitions
              WHERE  status = 'UNUSABLE' AND tablespace_name = 'SYSAUX') LOOP
      run('ALTER INDEX ' || q(i.index_owner) || '.' || q(i.index_name)
          || ' REBUILD PARTITION ' || q(i.partition_name));
    END LOOP;
  ELSE
    DBMS_OUTPUT.PUT_LINE('(after the moves, all UNUSABLE indexes will be rebuilt)');
  END IF;

  DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
  DBMS_OUTPUT.PUT_LINE('Statements ' || CASE c_do WHEN 'Y' THEN 'OK: ' ELSE 'planned: ' END
    || v_ok || ', failed: ' || v_fail);
END;
/

-- remaining UNUSABLE indexes (should return no rows after c_do = 'Y')
SELECT owner, index_name, status FROM dba_indexes WHERE status = 'UNUSABLE'
UNION ALL
SELECT index_owner, index_name || ':' || partition_name, status
FROM   dba_ind_partitions WHERE status = 'UNUSABLE';
