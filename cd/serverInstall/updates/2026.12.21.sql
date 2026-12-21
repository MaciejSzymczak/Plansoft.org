--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.21', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.21 - classes with many groups (lecturers, rooms): the lists in CLASSES.CALC_* were cut
-- =====================================================================
-- A class keeps the lists of its objects in CLASSES (CALC_LEC_IDS / CALC_GRO_IDS / CALC_ROM_IDS / CALC_RESCAT_IDS:
-- 255 characters, CALC_LECTURERS / CALC_GROUPS / CALC_ROOMS: 500 characters). planner_utils cut longer lists without
-- a message, also in the middle of an id. The program reads the class for edition from these columns, so after
-- the edition of a class with e.g. 90 groups (OK without any change) only the first 32 groups were left.
-- Now the columns have 4000 bytes (about 500 ids of 7 digits); planner_utils builds the lists in PL/SQL and cuts
-- a too long list after the last whole item. The program (version 2026-12-21) allows at most 500 objects of one
-- type in one class.
-- Widening a VARCHAR2 column changes only the definition of the table: the rows are not rewritten and no space is
-- used (a value takes as many bytes as it has). Oracle 11g compatible. No new objects, no changes of data.
-- The classes already saved with a cut list are not repaired (the cut groups are not in the database any more).
-- =====================================================================

begin
  for c in (select c.table_name, c.column_name
              from user_tab_columns c, user_tables t
             where t.table_name = c.table_name
               and c.column_name in ('CALC_LEC_IDS', 'CALC_GRO_IDS', 'CALC_ROM_IDS', 'CALC_RESCAT_IDS',
                                     'CALC_LECTURERS', 'CALC_GROUPS', 'CALC_ROOMS')
               and c.data_type = 'VARCHAR2'
               and c.data_length < 4000
             order by c.table_name, c.column_name) loop
    execute immediate 'alter table ' || c.table_name || ' modify (' || c.column_name || ' varchar2(4000 byte))';
    dbms_output.put_line(c.table_name || '.' || c.column_name || ' -> varchar2(4000)');
  end loop;
end;
/

@@Packages/planner_utils.sql

-- the widened columns: all should have 4000
set linesize 200 pagesize 100
select table_name, column_name, data_length from user_tab_columns
 where column_name in ('CALC_LEC_IDS', 'CALC_GRO_IDS', 'CALC_ROM_IDS', 'CALC_RESCAT_IDS', 'CALC_LECTURERS', 'CALC_GROUPS', 'CALC_ROOMS')
   and table_name in (select table_name from user_tables)
 order by table_name, column_name;
