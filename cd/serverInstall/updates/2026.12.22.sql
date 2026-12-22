--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.22', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.22 - dependencies (EXCLUSIONS, in the program "Zależności", earlier "Wykluczenia"): the name and the import
-- =====================================================================
-- 1. The messages of the triggers GRO_CLA_ / LEC_CLA_ / ROM_CLA_EXCLUSIONS_T (ORA-20060) use the new name:
--    "Grupy A i B są od siebie zależne - nie mogą mieć zajęć w tym samym czasie (...)". The logic is not changed
--    (DATE_FROM / DATE_TO are still not used by the triggers).
-- 2. New column EXCLUSIONS.INTEGRATION_ID - the key of the import "Zależności" from Excel, with the index
--    EXCLUSIONS_INTEGRATION_ID_I (the import finds / deletes the dependencies by Integration Id).
-- 3. Import of the timetable from Excel (cla_interface_pkg): a row identical with an existing class (the same term, subject,
--    form, lecturers, groups and rooms) with other descriptions (Info dla studentów / planistów, Opis 3, Opis 4), fill or
--    colour updates them in that class (status UPD) - until now it was skipped (DUP) and the changes of the file were lost.
--    Classes of another planner (not the owner) are not changed (ERR).
-- No changes of data. Oracle 11g compatible.
-- =====================================================================

declare
  v_cnt number;
begin
  select count(*) into v_cnt from user_tab_columns where table_name = 'EXCLUSIONS' and column_name = 'INTEGRATION_ID';
  if v_cnt = 0 then
    execute immediate 'alter table exclusions add (integration_id varchar2(255))';
  end if;
  select count(*) into v_cnt from user_indexes where index_name = 'EXCLUSIONS_INTEGRATION_ID_I';
  if v_cnt = 0 then
    execute immediate 'create index exclusions_integration_id_i on exclusions (integration_id)';
  end if;
end;
/

@@Packages/gro_cla_exclusions_t.sql
@@Packages/lec_cla_exclusions_t.sql
@@Packages/rom_cla_exclusions_t.sql
@@Packages/cla_interface_pkg.sql

select trigger_name, status from user_triggers where trigger_name like '%CLA_EXCLUSIONS_T' order by 1;

-- public synonyms of all the objects (no new objects here - a safety net: CLA_INTERFACE, CLA_INTERFACE_PKG, SPL_*, SUB_TOPICS
-- were found without synonyms in a database updated by hand; without them the other users get ORA-00942)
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
