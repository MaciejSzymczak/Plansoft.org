CHECK OCCUPATION (LIMIT 12GB!)
=======================================================

select tablespace_name,sum(bytes)/1024/1024/1024 size_in_gb, file_name from dba_data_files group by tablespace_name, file_name

-- XE checks the 12 GB limit against the ALLOCATED size of the datafiles (dba_data_files),
-- not against dba_segments. allocated_gb may exceed 12 (SYSAUX/UNDO are allocated once and
-- never shrink); what really matters is users_free_mb = room for application data.
SELECT ROUND(SUM(bytes)/1024/1024/1024,2)      AS allocated_gb,
       12                                      AS limit_gb,
       ROUND(12 - SUM(bytes)/1024/1024/1024,2) AS free_to_limit_gb,
       (SELECT ROUND(SUM(bytes)/1024/1024) FROM dba_free_space
         WHERE tablespace_name = 'USERS')      AS users_free_mb
FROM   dba_data_files;

--search for candidates to clear
SELECT owner,
       segment_name,
       segment_type,
       ROUND(bytes/1024/1024,2) MB
FROM dba_segments
ORDER BY bytes DESC
FETCH FIRST 20 ROWS ONLY;

connect as sys

-- purge audit trails (AUD$, unified), event log and history tables - the same as the nightly job AUDIT_PURGE
EXEC purge_audit_trail(31);

purge dba_recyclebin;
-- OBSOLETE since 2026.12.08 (AWR, advisors and Auto STS are switched off): the WRI$/WRH$ lines below are not needed.
truncate table WRI$_ADV_OBJECTS;
truncate table WRI$_SQLSET_PLAN_LINES;

SELECT COUNT(DISTINCT sql_id)
FROM v$sql;

--confirmation
SELECT baseline_id, baseline_name, baseline_type, moving_window_size
FROM dba_hist_baseline
WHERE baseline_type = 'MOVING_WINDOW';


SELECT COUNT(*) FROM dba_hist_snapshot
WHERE end_interval_time < SYSDATE - 9;

-- OBSOLETE since 2026.12.08 (AWR switched off) - the whole WRH$_SQLTEXT part down to REBUILD is not needed.
-- Do not use "_oracle_script": an unsupported hidden parameter (risky on a user database).
-- sprawdź czy segment ma movement enabled
SELECT table_name, row_movement 
FROM dba_tables 
WHERE table_name = 'WRH$_SQLTEXT';

-- jeśli DISABLED, włącz:
ALTER TABLE SYS.WRH$_SQLTEXT ENABLE ROW MOVEMENT;

TRUNCATE TABLE SYS.WRH$_SQLTEXT DROP STORAGE;
ALTER SESSION SET CONTAINER = CDB$ROOT;   -- lub XEPDB1, tam gdzie leży segment
TRUNCATE TABLE SYS.WRH$_SQLTEXT DROP STORAGE;

--SELECT name, open_mode FROM v$pdbs;
ALTER SESSION SET CONTAINER = XEPDB1;

ALTER SESSION SET CONTAINER = CDB$ROOT;
ALTER TABLE SYS.WRH$_SQLTEXT SHRINK SPACE;

SELECT * FROM TABLE(dbms_space.asa_recommendations()) 
WHERE tablespace_name = 'SYSAUX';

2026.10.15
ALTER SESSION SET CONTAINER = XEPDB1;
ALTER SESSION SET "_oracle_script" = TRUE;

TRUNCATE TABLE SYS.WRH$_SQLTEXT DROP ALL STORAGE;

ALTER SESSION SET "_oracle_script" = FALSE;

ALTER SESSION SET CONTAINER = XEPDB1;

REBUILD
=======================================================

ALTER TABLE CLASSES ENABLE ROW MOVEMENT;
ALTER TABLE CLASSES SHRINK SPACE CASCADE;
ALTER TABLE CLASSES DISABLE ROW MOVEMENT;

BEGIN
  FOR idx IN (
    SELECT index_name
    FROM dba_indexes
    WHERE owner = 'PLANNER'
  ) LOOP
    BEGIN
    EXECUTE IMMEDIATE 'ALTER INDEX "' || idx.index_name || '" REBUILD';
    EXCEPTION WHEN OTHERS THEN NULL; END;
  END LOOP;
END;
/

SOFT CLEAN
=======================================================
select table_name, num_rows from all_tables where owner = 'PLANNER' order by num_rows desc
truncate table CLASSES_HISTORY;
truncate table LECTURERS_HISTORY;
truncate table GRO_CLA_HISTORY;
truncate table LEC_CLA_HISTORY;
truncate table ROM_CLA_HISTORY;
truncate table FORMS_HISTORY;

--not working ORA-03297
--alter database datafile 'C:\APP\EXT.MSZYMCZAK\PRODUCT\21C\ORADATA\XE\XEPDB1\SYSAUX01.DBF' resize 6g; 

2. Health check
SELECT LISTAGG(name, ', ') WITHIN GROUP (ORDER BY name) AS GRUPY_DUPLIKATY
FROM groups
GROUP BY upper(name)
having count(1)>1
order by 1

OTHERS
======================================================

3. Pliki na dysku serwera. Nie liczą się do 12 GB, ale potrafią zająć gigabajty:
- listener.log rośnie bez końca, bo każde połączenie to jeden wiersz. Można wyłączyć jego logowanie (LOGGING_LISTENER = OFF w listener.ora) albo czyścić go okresowo.
- Pliki śladu i alert log (diag\rdbms\xe\xe\trace): można ustawić automatyczne usuwanie po kilku dniach poleceniem adrci.
- Audyt operacji SYS: na Windows trafia do Dziennika zdarzeń Windows. Wyłącza go audit_sys_operations = FALSE, ale to wymaga restartu bazy.


