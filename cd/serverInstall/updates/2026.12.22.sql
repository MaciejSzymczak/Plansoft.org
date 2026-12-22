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

select trigger_name, status from user_triggers where trigger_name like '%CLA_EXCLUSIONS_T' order by 1;
