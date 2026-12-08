SET SERVEROUTPUT ON

-- Shrink datafiles to high-water mark + 64 MB (skips SYSTEM, UNDO, TEMP)
--    RESIZE never removes used blocks: Oracle refuses with ORA-03297 instead.
DECLARE
  c_margin   CONSTANT NUMBER := 64 * 1024 * 1024;
  c_min_gain CONSTANT NUMBER := 50 * 1024 * 1024;
  v_target_m NUMBER;
  v_sql      VARCHAR2(1000);
  v_total    NUMBER := 0;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'XEPDB1' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Connected to '
      || SYS_CONTEXT('USERENV','CON_NAME') || ', expected XEPDB1. Nothing done.');
  END IF;
  FOR f IN (
    SELECT df.file_name, df.tablespace_name, df.bytes, ts.block_size,
           (SELECT NVL(MAX(e.block_id + e.blocks - 1), 0)
              FROM dba_extents e
             WHERE e.file_id = df.file_id) AS hwm_block
    FROM   dba_data_files df
    JOIN   dba_tablespaces ts ON ts.tablespace_name = df.tablespace_name
    WHERE  ts.contents = 'PERMANENT'
    AND    df.tablespace_name <> 'SYSTEM'
    ORDER  BY df.file_id
  ) LOOP
    v_target_m := CEIL(((f.hwm_block + 1) * f.block_size + c_margin) / 1024 / 1024);
    IF f.bytes - v_target_m * 1024 * 1024 < c_min_gain THEN
      DBMS_OUTPUT.PUT_LINE(RPAD(f.tablespace_name,12) || ' SKIP  '
        || ROUND(f.bytes/1024/1024) || ' MB (used blocks near end of file)');
    ELSE
      v_sql := 'ALTER DATABASE DATAFILE ''' || f.file_name || ''' RESIZE ' || v_target_m || 'M';
      BEGIN
        EXECUTE IMMEDIATE v_sql;
        v_total := v_total + (f.bytes - v_target_m * 1024 * 1024);
        DBMS_OUTPUT.PUT_LINE(RPAD(f.tablespace_name,12) || ' DONE  '
          || ROUND(f.bytes/1024/1024) || ' MB -> ' || v_target_m || ' MB');
      EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(RPAD(f.tablespace_name,12) || ' FAIL  ' || SQLERRM
          || ' (file unchanged)');
      END;
    END IF;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('Freed: ' || ROUND(v_total/1024/1024) || ' MB');
END;
/
