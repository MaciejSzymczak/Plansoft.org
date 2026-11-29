--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.06.05', 'INSTALLED');
commit;

--#MANUAL Utwórz autoryzację WSZYSTKO (2026.06.05).
@@Packages/cnt.sql
