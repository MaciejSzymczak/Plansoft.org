--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.07.25', 'INSTALLED');
commit;

CONNECT sys AS SYSDBA
ALTER SYSTEM SET cursor_sharing = FORCE SCOPE=BOTH;
GRANT EXECUTE ON SYS.DBMS_LOCK TO PLANNER;

CONNECT planner

ALTER TABLE planners
DROP COLUMN cal_id;

@@Packages/planner_utils.sql
