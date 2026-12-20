--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.19', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.19 - faster loading of the grid: planner_utils.insert_dependency_classes
-- =====================================================================
-- The grid calls insert_dependency_classes (dependency classes of the hierarchy of resources) for every
-- shown resource on every load. Two quick exits, the results are the same as before:
--   1. the hierarchy is switched off for the type of the resource (CHILDS_AND_PARENTS_ROM / _GRO / _LEC = '-')
--      - nothing to do;
--   2. the resource has no parents and no children and no dependency classes in the period - nothing to do.
-- The only difference: with the hierarchy switched off a period which does not exist (or no period) is no
-- longer an error (ORA-01403) - the procedure did nothing in that case anyway.
-- No new objects, no changes of data.
-- =====================================================================

@@Packages/planner_utils.sql
