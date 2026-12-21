--select * from system_parameters where name like 'VERSION%' order by name desc
INSERT INTO system_parameters (name,value) VALUES ('VERSION 2026.12.20', 'INSTALLED');
commit;

-- =====================================================================
-- 2026.12.20 - false "Inny uzytkownik wlasnie modyfikuje dane" (ORA-20050) for classes without lecturers or rooms
-- =====================================================================
-- planner_utils.insert_classes locks every resource of a class for the day and hour (DBMS_LOCK, no waiting),
-- so that two users cannot save conflicting classes at the same moment. A class without lecturers (or rooms)
-- locked an empty id instead ('CLA:L::<day>:<hour>'), the same key for all such classes: two unrelated classes
-- without e.g. a room, saved by two users at the same day and hour, gave the error until the first user's
-- changes were committed. Empty ids are not locked now; real resources are locked as before.
-- No new objects, no changes of data.
-- =====================================================================

@@Packages/planner_utils.sql

-- =====================================================================
-- 2026.12.20 - exclusions guaranteed by the database: triggers GRO_CLA_ / LEC_CLA_ / ROM_CLA_EXCLUSIONS_T
-- =====================================================================
-- Groups excluded from each other (table EXCLUSIONS, tab "Wykluczenia" of the groups) must not have classes
-- at the same time. Until now only the program checked it before saving - two planners saving at the same moment,
-- an import or a script could still create a conflict. The new trigger checks every written row of GRO_CLA:
--   - a class of an excluded group at the same day and hour -> error ORA-20060, the operation is rolled back;
--   - another user writing a class with exclusions at the same day and hour, not committed yet -> ORA-20050
--     "Inny uzytkownik wlasnie modyfikuje dane, sprobuj za chwile" (save again a moment later).
-- Groups without exclusions: one index lookup per written row, nothing more.
-- Conflicts which already exist are not changed - the query at the end lists them (fix them by hand).
-- New objects: triggers (no public synonyms needed). No changes of data.
-- =====================================================================

@@Packages/gro_cla_exclusions_t.sql

-- the same for lecturers (LEC_CLA) and rooms / resources (ROM_CLA): their exclusions are managed in FBrowseLECTURERS /
-- FBrowseROOMS (tab of the dependent objects) and in WEB
@@Packages/lec_cla_exclusions_t.sql
@@Packages/rom_cla_exclusions_t.sql

-- conflicts of exclusions which already exist (the trigger checks only new writes): the list should be empty
set linesize 200 pagesize 100
column grupa format a30
column wykluczona format a30
select ga.abbreviation grupa, gb.abbreviation wykluczona, to_char(a.day, 'YYYY-MM-DD') dzien, a.hour godzina
  from (select distinct least(res_id, res_id_excluded) id1, greatest(res_id, res_id_excluded) id2 from exclusions) e
  join gro_cla a on a.gro_id = e.id1 and a.no_conflict_flag is null
  join gro_cla b on b.gro_id = e.id2 and b.no_conflict_flag is null and b.day = a.day and b.hour = a.hour and b.cla_id <> a.cla_id
  join groups ga on ga.id = e.id1
  join groups gb on gb.id = e.id2
 order by a.day, a.hour, 1, 2;
column zasob format a30
column wykluczony format a30
select ra.name zasob, rb.name wykluczony, to_char(a.day, 'YYYY-MM-DD') dzien, a.hour godzina
  from (select distinct least(res_id, res_id_excluded) id1, greatest(res_id, res_id_excluded) id2 from exclusions) e
  join (select lec_id res_id, cla_id, day, hour from lec_cla where no_conflict_flag is null
        union all select rom_id, cla_id, day, hour from rom_cla where no_conflict_flag is null) a on a.res_id = e.id1
  join (select lec_id res_id, cla_id, day, hour from lec_cla where no_conflict_flag is null
        union all select rom_id, cla_id, day, hour from rom_cla where no_conflict_flag is null) b
    on b.res_id = e.id2 and b.day = a.day and b.hour = a.hour and b.cla_id <> a.cla_id
  join resources ra on ra.id = e.id1
  join resources rb on rb.id = e.id2
 order by a.day, a.hour, 1, 2;
