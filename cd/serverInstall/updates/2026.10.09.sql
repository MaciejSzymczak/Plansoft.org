--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.10.09', 'INSTALLED');
commit;

--#IF_EXISTS PACKAGE USOS_DZ_PROWADZACY_GRUP
@@Packages/usos_dz_prowadzacy_grup.sql

CONNECT sys AS SYSDBA
ALTER SYSTEM SET cursor_sharing = FORCE SCOPE=BOTH;
