--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.07.06', 'INSTALLED');
commit;

@@Packages/planner_utils.sql
