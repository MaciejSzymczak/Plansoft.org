create or replace package SPL_PKG is

   /*****************************************************************************************************************************
   |* Study plan 2 (Plan2) - module SPL_ (Study PLan)
   |
   |  SPL_ITEMS     - study plan items: period, group, subject, form, lecturer (optional), planned hours
   |  SPL_ITEM_CLA  - classes linked to a study plan item (equivalent of TT_CLA)
   |
   |  A class is linked to an item when:
   |    - classes.day is within the item period (periods.date_from .. periods.date_to)
   |    - classes.hour <= periods.hours_per_day
   |    - classes.for_id = item form
   |    - classes.sub_id = item subject, or the item subject is a child of classes.sub_id (STR_ELEMS)
   |    - at least one group of the class (GRO_CLA, also derived child groups) = item group
   |    - item lecturer is empty, or at least one lecturer of the class (LEC_CLA) = item lecturer
   |  Hours of a class = fill/100 * grids.duration (the same formula as TT_CLA.UNITS), rounded to GRID_DECIMAL_PLACES.
   |
   |  Oracle 11g or later (LISTAGG); no identity columns.
   |  The procedures do NOT commit - the application controls the transaction.
   |
   | History
   | 2026.11.21 Maciej Szymczak created
   \-----------------------------------------------------------------------------------------------------------------------------*/

    -- Recalculates links (SPL_ITEM_CLA) and SPL_ITEMS.SCHEDULED_HOURS.
    -- Scope: one item (pItemId), or all items of a period (pPerId), or all items (both null).
    procedure recalc (pPerId number default null, pItemId number default null);

    -- Recalculates the items given as a comma separated list of ids, e.g. '12,15,18'.
    procedure recalc_items (pItemIds varchar2);

    -- Deletes the study plan of the period for the given group OR lecturer OR subject (exactly one of them)
    -- and generates it again from the classes of the period. Returns the number of created items.
    -- Items are created per group, subject, form; the lecturer is set only when generating for a lecturer.
    function generate_from_classes (pPerId number, pGroId number default null, pLecId number default null, pSubId number default null) return number;

    -- "Utworz plan na podstawie zajec": the plan of group pGroTo in period pPerTo is replaced by the items created from
    -- the classes of group pGroFrom (directly assigned) in period pPerFrom - one item per subject and form,
    -- with pWithLecturers = 'Y' per subject, form and lecturer (a class with two lecturers counts for both;
    -- a class without lecturer gives an item without lecturer). Then the new items are linked to the classes of pPerTo.
    procedure create_from_classes (pPerFrom number, pGroFrom number, pPerTo number, pGroTo number, pWithLecturers varchar2 default 'N');

    -- Hours of the classes still to be planned (planned - scheduled, not less than 0).
    function hours_to_schedule (pItemId number) return number;

    -- Scheduled hours of the item calculated from the current classes (the same rules as recalc),
    -- without changing SPL_ITEM_CLA / SPL_ITEMS (no DML - no row locks between planners).
    -- Used by the "Plan studiow" list in the main window, which is refreshed after every change of classes.
    function scheduled_hours_now (pItemId number) return number;

    -- "Pobierz dane z programu Excel" | "Plan studiow" when Plan2 is switched on.
    -- The rows of the file are in TT_INTERFACE (created_by = user), the same template as for TT_COMBINATIONS:
    -- lecturer (optional), group, subject, form, period, number of classes (= planned hours).
    -- Rows with unknown objects get TT_INTERFACE.MESSAGE (shown by tt_interface_pkg.getReport).
    -- pDeleteExisting = 'Y': the current plan of the groups and periods of the file is deleted first.
    -- A row with Integration Id (column G) updates the item with this Integration Id; a row without it - the item with
    -- the same period, group, subject, form and lecturer. Items are created or updated (planned hours), then linked to
    -- the classes (recalc). A row with Integration Id only (other columns empty) deletes the item - in UFMassImport.
    procedure import_from_interface (pDeleteExisting varchar2 default 'N');
    -- the report of import_from_interface (HTML): rows imported / with errors, created objects (lecturers, groups, subjects,
    -- forms - like the import of the timetable), the rows with errors. import_report_prepare / report_chunk - for Delphi
    function import_report return clob;
    function import_report_prepare return number;

    -- "Rozplanuj": terms for the hours of the item still to be planned (planned - scheduled_hours_now), without DML.
    --   pMode     FIRST - the first free terms; EVEN - the same weekday and hour every week
    --   pWeekday  0 - any day, 1..7 - Monday..Sunday first (then the next days of the week, when it is not enough)
    --   pHourFrom, pHourTo - rows of the grid; pBlock - rows one after another in one meeting
    --   pLecId    lecturer (null - the lecturer of the item; none - without a lecturer or pLecMode), pRomId - room (optional)
    --   pDays     days of the week allowed ('+'/'-' x 7, Monday first; null - all); the days hidden in the period never
    --   pDayPos   ANY | START - the first class of the group that day | END - the last class of the group that day
    --   pSemPos   ANY (EVEN: spread evenly) | START - the beginning of the semester | END - the end of the semester
    --   pMinLecPct  not a lecture: at least this % of the lecture hours of the subject (group) before the class
    --   pMaxDay, pMaxWeek - max hours of the item per day / per week (with the classes already in the timetable)
    --   pLecMode  no lecturer: HIST - lecturers who taught the subject, KEYW - the subject in the keywords (DESC2);
    --             one lecturer for all terms (the first one who covers the hours, otherwise the one who covers most)
    --   pRomMode  no room: HIST - rooms used for the subject, KEYW - the subject in the keywords; pRomCatId - rooms only
    --   pCheckCap Y (null) - the room must have enough places for the group (ROOMS.ATTRIBN_01 >= GROUPS.NUMBER_OF_PEOPLES,
    --             empty - no limit); rooms to choose from: the smallest sufficient room first. N - no check
    --   pGroMaxDay, pLecMaxDay - max hours per day of the group / the lecturer (all their classes + the meeting)
    --   pMinGapDays - min days between the meetings of the item (proposed and already in the timetable); null, 1 - other days
    --   pPlanPerId  - the period whose weeks are used (e.g. "2025Z_parzyste" - the weeks hidden in it are left out), its
    --                 days of the week and days off too; the dates - common with the period of the item. null - the item's
    --   pLecWeek    - Y: not a lecture - in a week with a lecture of the subject (for the group) after the first lecture
    --   pPlaId      - planner or role (LEC_PLA / ROM_PLA): lecturers and rooms to choose from only with permissions
    --   pBreakFrom, pBreakTo - lunch break: at least one row from .. to free for the group
    --   pMaxGapDays - max days from the nearest meeting of the item (proposed or already in the timetable)
    --   pRomMode FORM - rooms with the form of the item (e.g. "Laboratorium") in the keywords
    --   pTogether   - ids of other items (e.g. laboratories of the subgroups) planned at the same time, in parallel: their
    --                 groups and lecturers free too, each in another room (from the rooms to choose from); hours - the least
    --                 of the items; their terms with the 7th field - the id of the item
    --   pLecDay     - not a lecture: SAME - only on a day with a lecture of the subject (for the group), OTHER - not on such a day
    --   pFreeDay    - Y: the group keeps at least one day of the week (days shown in the period) without classes
    --   pMode BEST  - the terms with the lowest cost in the whole period (fewest gaps, preferred terms), one per day
    --   pSameHour   - Y: EVEN - the same hour also on the next days of the week (when one day is not enough)
    --   pLecSame    - Y: lecturers to choose from - first the ones teaching the subject (the form) in the period (other groups)
    --   pAdjItem, pAdjMode - directly AFTER / BEFORE / next to (ANY) the classes of another item (adjacent_items) the same
    --                 day; the room of those classes first
    --   pGroSpan    - max hours from the first to the last class of the group in a day (with the meeting)
    --   pOneBuilding - Y: the classes of the group / the lecturer directly before and after in the same building
    --                 (ROOMS.GOOGLE_LOCATION: the text in brackets, e.g. "(Budynek A)", otherwise the coordinates)
    --   pRomBalance - Y: rooms to choose from - the least used in the period first (after the capacity)
    --   pRomMode GROUP - rooms where the group has most classes in the period
    -- Result head: '<status>;<hours to plan>;<not covered>;<note>;<cost of the proposal>'
    -- The cost also includes a new day for the group (no classes of the group that day) x 4 - single classes in a day avoided.
    -- Rooms (more than one to choose from): one room for all terms first (the first one of the list which covers all
    -- hours, at most 8 tried); otherwise for each term the first free room.
    -- The best term of a day (and the best hour of "the same day and hour every week") - the lowest cost:
    --   gaps of the group (empty hours between its classes) x 1, new gaps of the lecturer x 1, the hours of the meeting
    --   over 8 hours of the group in the day x 4, BEST: the hours of the item in a week over its share of the weeks x 3
    --   + preferred terms (RES_HINTS, "Preferowane terminy") of the lecturer, the group and the room: ratio < 0 (not
    --     preferred) x 3, ratio > 0 (preferred) x -1, per row, in proportion to ratio / 999;
    --   of equal ones the earliest (the latest at the end of the day).
    -- Not all hours covered (PART): the note says why - the share of the terms (chosen days and hours) rejected for
    -- each reason (the group, the lecturer, no room, days off, limits, ...).
    -- A term is free when the lecturer, the group and the room (with excluded resources, planner_utils) have no classes,
    -- the day is shown in the period, the week is not hidden and it is not a day off (holiday_days). The rows hidden
    -- in the period (ATTRIBS_15) are not taken into account - the classes can be put there too.
    -- The rules of the school (planner_utils_ext.before_insert_classes - different in each school): a row rejected
    -- (false, an error or another day) is not proposed. planner_utils_ext.after_insert_classes can be checked only
    -- by inserting - the window "Rozplanuj" adds each term alone and reports the rejected ones.
    -- One meeting per day. Result: 'OK;<hours to plan>;<hours not covered>;<note>' or 'PART;..' or 'DONE;0;0' or
    -- 'ERR;<message>', then the terms '|yyyy-mm-dd;hour;hours;meeting;lecturer id;room id' (one per row of the grid).
    function propose (pItemId number, pMode varchar2, pWeekday number, pHourFrom number, pHourTo number, pBlock number
                    , pLecId number default null, pRomId number default null
                    , pDays varchar2 default null, pDayPos varchar2 default null, pSemPos varchar2 default null
                    , pMinLecPct number default null, pMaxDay number default null, pMaxWeek number default null
                    , pLecMode varchar2 default null, pRomMode varchar2 default null, pRomCatId number default null
                    , pCheckCap varchar2 default null, pGroMaxDay number default null, pLecMaxDay number default null
                    , pMinGapDays number default null, pPlanPerId number default null, pLecWeek varchar2 default null
                    , pPlaId number default null, pBreakFrom number default null, pBreakTo number default null
                    , pMaxGapDays number default null, pTogether varchar2 default null, pLecDay varchar2 default null
                    , pFreeDay varchar2 default null, pSameHour varchar2 default null, pLecSame varchar2 default null
                    , pAdjItem number default null, pAdjMode varchar2 default null, pGroSpan number default null
                    , pOneBuilding varchar2 default null, pRomBalance varchar2 default null) return varchar2;

    -- "Rozplanuj" window: 'is lecture (1/0);days shown in the period (+/- x 7, Monday first);hours to plan;planned hours;
    -- difficulty (item_difficulty)'
    function schedule_info (pItemId number) return varchar2;

    -- "Rozplanuj" window, "Bezpośrednio obok zajęć": the items of the period of the same group (or its excluded groups)
    -- or the same subject, with classes: 'id;subject, form - group|...'
    function adjacent_items (pItemId number) return varchar2;

    -- report "Sugestie: mniej okienek grup" (HTML): moving classes of one group (only this group; the first or the last
    -- classes of a block of the same classes) to other rows of the same day which reduces the gaps of the group and does
    -- not make worse the day of its lecturers (no new gaps), the group, the lecturers and the room free, the rules of the
    -- school allow it (planner_utils_ext.before_insert_classes with the data of the class at the new row). Gaps - empty
    -- cells of the grid (rows; no durations, no times). One suggestion per group and day (the best one: the most gaps
    -- less of the group and the lecturers together, then the fewest classes moved, the shortest move, the most gaps
    -- less of the group; applying it - make the report again). Groups: pGroIds (comma separated) or all
    -- groups with classes in the period. gap_suggestions_prepare / report_chunk - for Delphi
    function gap_suggestions (pPerId number, pGroIds varchar2 default null) return clob;
    function gap_suggestions_prepare (pPerId number, pGroIds varchar2 default null) return number;
    -- the moves of the last gap_suggestions (window "Sugestie: mniej okienek grup", "Zmień rozkład zgodnie z sugestiami").
    -- Each suggestion is found on the timetable with the suggestions before it applied - all of them can be made one by
    -- one. gap_moves_prepare: the moves as text (report_chunk), 'suggestion;class id;yyyymmdd;row from;row to|...',
    -- returns its length. gap_moves_owners: the owners of the classes moved ('|' separated). gap_moves_noperm: the
    -- classes moved with a lecturer / group / room without the permission of the planner pPlaId (LEC_PLA, GRO_PLA,
    -- ROM_PLA) - their number
    function gap_moves_prepare return number;
    function gap_moves_owners return varchar2;
    function gap_moves_noperm (pPlaId number) return number;

    -- "Rozplanuj" window, "Tygodnie z okresu": the periods (not weeks) with common dates with the period of the item,
    -- the period of the item first: 'id;name|id;name...'
    function plan_periods (pItemId number) return varchar2;

    -- difficulty of the item (%): hours still to plan / free terms of the group and the lecturer in the period (days
    -- shown, weeks not hidden, no days off) x 100. Over 100 - not possible without changes
    function item_difficulty (pItemId number) return number;

    -- "Rozplanuj" of the checked items: the ids (comma separated) in the order of the plan (SORT_ORDER, subject, form,
    -- group, lecturer - like the list "Plan studiów"); pMode HARD - the most difficult first (item_difficulty), comma separated
    function order_items (pItemIds varchar2, pMode varchar2 default null) return varchar2;

    -- quality report (HTML) of the groups of the items (period, group): the plan (planned / scheduled), gaps, long days,
    -- single classes in a day, conflicts of the group, rooms too small
    function quality_report (pItemIds varchar2) return clob;

    -- the report for clients which cannot read a CLOB (Delphi 7 / ADO): quality_report_prepare creates the report in the
    -- session and returns its length; report_chunk - 1000 characters from pOffset (1, 1001, ...) as varchar2
    function quality_report_prepare (pItemIds varchar2) return number;
    function report_chunk (pOffset number) return varchar2;

    -- Topics of classes (SUB_TOPICS): the list of topics of a subject, one per meeting, in order; for one form or for all
    -- forms of the subject (FOR_ID empty - used when the form has no list of its own). Meeting - the classes of a group
    -- with the subject and form in the next rows of one day (rows 1-2: one meeting). The meetings of a group are numbered
    -- by date within the period (the semester); a class of more groups (a joint lecture) is counted once for each of its
    -- groups and gets the highest number of its groups (groups with a different number of meetings before - the report
    -- shows them). The classes of the subjects pSubIds (comma separated) in the period pPerId, only of the forms with a list.
    --   topics_summary - the lists of the subject: 'Wykład: 15, Ćwiczenia: 10, wszystkie formy: 12' (LISTAGG)
    --   topics_owners  - the owners of those classes ('|' separated, '-' empty owner); the application passes those which
    --                    the planner may change (only the owner of a class may change it) as pOwners ('|' separated)
    --   topics_prepare - the preview (HTML, report_chunk), returns its length
    --   topics_apply   - CLASSES.DESC3 (Opis 3, named in Plik | Ustawienia konfiguracyjne | Opis dla zajęcia; the application
    --                    names it "Temat zajęć" when it has no name) := the topic of the meeting by a direct UPDATE (only the text
    --                    of the class changes - no conflicts possible, no API needed), only the classes of the owners
    --                    pOwners and only when the text is different. Does not commit. topics_result - its result:
    --                    'changed;same;not owned;no topic;mismatch' (numbers of classes)
    function topics_summary (pSubId number) return varchar2;
    function topics_owners (pPerId number, pSubIds varchar2) return varchar2;
    function topics_prepare (pPerId number, pSubIds varchar2, pOwners varchar2) return number;
    procedure topics_apply (pPerId number, pSubIds varchar2, pOwners varchar2);
    function topics_result return varchar2;

    -- the form is a lecture (name "Wyk...", abbreviation W / WYK): 1 / 0
    function is_lecture (pForId number) return number;
end;
/

create or replace package body SPL_PKG is

gDecimalPlaces number := 4;
gReport        clob;   -- quality_report_prepare / report_chunk
gCreated       varchar2(4000);   -- import_from_interface: created objects (cla_interface_pkg.createdObjects)
-- gap_suggestions: the moves of the suggestions (gap_moves_prepare)
type tMvNums  is table of number index by pls_integer;
type tMvDates is table of date index by pls_integer;
gMvSeq tMvNums; gMvCla tMvNums; gMvDay tMvDates; gMvOld tMvNums; gMvNew tMvNums;
gMvN   pls_integer := 0;
-- topics_load: the classes with a list of topics (topics_prepare / topics_apply)
type tTp is record (id number, day date, hour number, sub_id number, sub_name subjects.name%type, for_name forms.name%type,
                    groups classes.calc_groups%type, mx number, mn number, cur classes.desc3%type,
                    topic sub_topics.topic%type, cnt number, owner classes.owner%type, allowed number);
type tTps is table of tTp index by pls_integer;
gTp tTps;
gTpResult varchar2(200);   -- topics_apply: 'changed;same;not owned;no topic;mismatch'

---------------------------------------------------------------------------------------------------------------------------------------
-- the id and its excluded resources (planner_utils.get_excluded_res_ids), comma separated
function excluded_ids (pId number) return varchar2 is
  v varchar2(4000);
begin
    if pId is null then return null; end if;
    begin
      execute immediate 'select planner_utils.get_excluded_res_ids(:p) from dual' into v using to_char(pId);
    exception when others then v := null;
    end;
    v := trim(both ',' from replace(replace(v, ';', ','), ' ', ''));
    return to_char(pId) || case when v is not null then ','||v end;
end;

function hx (p varchar2) return varchar2 is
begin
    return replace(replace(replace(p, '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
end;

---------------------------------------------------------------------------------------------------------------------------------------
procedure recalc_scope (pPerId number, pItemId number, pItemIds varchar2
                       , pGroId number default null, pLecId number default null, pSubId number default null) is
begin
    -- remove the old links of the items in scope
    delete from spl_item_cla
     where item_id in (select id from spl_items i
                        where (pItemId  is null or i.id = pItemId)
                          and (pPerId   is null or i.per_id = pPerId)
                          and (pItemIds is null or instr(','||pItemIds||',', ','||i.id||',') > 0)
                          and (pGroId is null and pLecId is null and pSubId is null
                               or (pGroId is not null and i.gro_id = pGroId)
                               or (pLecId is not null and i.lec_id = pLecId)
                               or (pSubId is not null and i.sub_id = pSubId)));

    -- link the matching classes
    insert into spl_item_cla (id, item_id, cla_id, hours)
    select spl_seq.nextval, item_id, cla_id, hours
      from (
        select i.id   item_id
             , cla.id cla_id
             , round(nvl(cla.fill,100)/100 * nvl(g.duration,1), gDecimalPlaces) hours
          from spl_items i
             , periods   per
             , classes   cla
             , grids     g
         where (pItemId  is null or i.id = pItemId)
           and (pPerId   is null or i.per_id = pPerId)
           and (pItemIds is null or instr(','||pItemIds||',', ','||i.id||',') > 0)
           and (pGroId is null and pLecId is null and pSubId is null
                or (pGroId is not null and i.gro_id = pGroId)
                or (pLecId is not null and i.lec_id = pLecId)
                or (pSubId is not null and i.sub_id = pSubId))
           and per.id  = i.per_id
           and cla.day between per.date_from and per.date_to
           and cla.hour <= nvl(per.hours_per_day, cla.hour)
           and g.no    = cla.hour
           and cla.for_id = i.for_id
           and (   cla.sub_id = i.sub_id
                or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = i.sub_id))
           and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = i.gro_id)
           and (   i.lec_id is null
                or exists (select 1 from lec_cla lc where lc.cla_id = cla.id and lc.lec_id = i.lec_id))
      );

    -- scheduled hours
    update spl_items i
       set scheduled_hours = nvl((select sum(hours) from spl_item_cla c where c.item_id = i.id), 0)
         , recalc_date     = sysdate
     where (pItemId  is null or i.id = pItemId)
       and (pPerId   is null or i.per_id = pPerId)
       and (pItemIds is null or instr(','||pItemIds||',', ','||i.id||',') > 0)
       and (pGroId is null and pLecId is null and pSubId is null
            or (pGroId is not null and i.gro_id = pGroId)
            or (pLecId is not null and i.lec_id = pLecId)
            or (pSubId is not null and i.sub_id = pSubId));
end;

---------------------------------------------------------------------------------------------------------------------------------------
procedure recalc (pPerId number default null, pItemId number default null) is
begin
    recalc_scope(pPerId, pItemId, null);
end;

---------------------------------------------------------------------------------------------------------------------------------------
procedure recalc_items (pItemIds varchar2) is
begin
    if pItemIds is null then return; end if;
    recalc_scope(null, null, replace(pItemIds, ' ', ''));
end;

---------------------------------------------------------------------------------------------------------------------------------------
function generate_from_classes (pPerId number, pGroId number default null, pLecId number default null, pSubId number default null) return number is
  vCount number;
  vScope number := 0;
begin
    if pPerId is null then
      raise_application_error(-20001, 'Podaj okres');
    end if;
    if pGroId is not null then vScope := vScope + 1; end if;
    if pLecId is not null then vScope := vScope + 1; end if;
    if pSubId is not null then vScope := vScope + 1; end if;
    if vScope <> 1 then
      raise_application_error(-20001, 'Podaj grupę albo wykładowcę albo przedmiot');
    end if;

    -- delete the current plan in scope (links are deleted by ON DELETE CASCADE)
    delete from spl_items
     where per_id = pPerId
       and (   (pGroId is not null and gro_id = pGroId)
            or (pLecId is not null and lec_id = pLecId)
            or (pSubId is not null and sub_id = pSubId));

    -- create the items from the classes of the period (directly assigned groups / lecturers only)
    insert into spl_items (id, per_id, gro_id, sub_id, for_id, lec_id, planned_hours, scheduled_hours)
    select spl_seq.nextval, pPerId, gro_id, sub_id, for_id, lec_id, hours, 0
      from (
        select gc.gro_id
             , cla.sub_id
             , cla.for_id
             , pLecId lec_id
             , round(sum(nvl(cla.fill,100)/100 * nvl(g.duration,1)), gDecimalPlaces) hours
          from periods per
             , classes cla
             , grids   g
             , gro_cla gc
         where per.id = pPerId
           and cla.day between per.date_from and per.date_to
           and cla.hour <= nvl(per.hours_per_day, cla.hour)
           and g.no      = cla.hour
           and gc.cla_id = cla.id
           and gc.is_child = 'N'
           and cla.sub_id is not null
           and cla.for_id is not null
           and (pGroId is null or gc.gro_id = pGroId)
           and (pSubId is null or cla.sub_id = pSubId)
           and (pLecId is null or exists (select 1 from lec_cla lc where lc.cla_id = cla.id and lc.lec_id = pLecId and lc.is_child = 'N'))
         group by gc.gro_id, cla.sub_id, cla.for_id
      );
    vCount := sql%rowcount;

    -- link the classes and calculate the scheduled hours of the new items only
    recalc_scope(pPerId, null, null, pGroId, pLecId, pSubId);
    return vCount;
end;

---------------------------------------------------------------------------------------------------------------------------------------
procedure create_from_classes (pPerFrom number, pGroFrom number, pPerTo number, pGroTo number, pWithLecturers varchar2 default 'N') is
begin
    if pPerFrom is null or pGroFrom is null or pPerTo is null or pGroTo is null then
      raise_application_error(-20001, 'Podaj okres i grupę (skąd i dokąd)');
    end if;

    delete from spl_items where per_id = pPerTo and gro_id = pGroTo;

    if pWithLecturers = 'Y' then
      insert into spl_items (id, per_id, gro_id, sub_id, for_id, lec_id, planned_hours, scheduled_hours)
      select spl_seq.nextval, pPerTo, pGroTo, sub_id, for_id, lec_id, hours, 0
        from (
          select cla.sub_id, cla.for_id, lc.lec_id
               , round(sum(nvl(cla.fill,100)/100 * nvl(g.duration,1)), gDecimalPlaces) hours
            from periods per, classes cla, grids g, gro_cla gc, lec_cla lc
           where per.id = pPerFrom
             and cla.day between per.date_from and per.date_to
             and cla.hour <= nvl(per.hours_per_day, cla.hour)
             and g.no = cla.hour
             and gc.cla_id = cla.id and gc.gro_id = pGroFrom and gc.is_child = 'N'
             and cla.sub_id is not null and cla.for_id is not null
             and lc.cla_id (+) = cla.id and lc.is_child (+) = 'N'
           group by cla.sub_id, cla.for_id, lc.lec_id
        );
    else
      insert into spl_items (id, per_id, gro_id, sub_id, for_id, lec_id, planned_hours, scheduled_hours)
      select spl_seq.nextval, pPerTo, pGroTo, sub_id, for_id, null, hours, 0
        from (
          select cla.sub_id, cla.for_id
               , round(sum(nvl(cla.fill,100)/100 * nvl(g.duration,1)), gDecimalPlaces) hours
            from periods per, classes cla, grids g, gro_cla gc
           where per.id = pPerFrom
             and cla.day between per.date_from and per.date_to
             and cla.hour <= nvl(per.hours_per_day, cla.hour)
             and g.no = cla.hour
             and gc.cla_id = cla.id and gc.gro_id = pGroFrom and gc.is_child = 'N'
             and cla.sub_id is not null and cla.for_id is not null
           group by cla.sub_id, cla.for_id
        );
    end if;

    recalc_scope(pPerTo, null, null, pGroTo);
end;

---------------------------------------------------------------------------------------------------------------------------------------
function propose (pItemId number, pMode varchar2, pWeekday number, pHourFrom number, pHourTo number, pBlock number
                , pLecId number default null, pRomId number default null
                , pDays varchar2 default null, pDayPos varchar2 default null, pSemPos varchar2 default null
                , pMinLecPct number default null, pMaxDay number default null, pMaxWeek number default null
                , pLecMode varchar2 default null, pRomMode varchar2 default null, pRomCatId number default null
                    , pCheckCap varchar2 default null, pGroMaxDay number default null, pLecMaxDay number default null
                    , pMinGapDays number default null, pPlanPerId number default null, pLecWeek varchar2 default null
                    , pPlaId number default null, pBreakFrom number default null, pBreakTo number default null
                    , pMaxGapDays number default null, pTogether varchar2 default null, pLecDay varchar2 default null
                    , pFreeDay varchar2 default null, pSameHour varchar2 default null, pLecSame varchar2 default null
                    , pAdjItem number default null, pAdjMode varchar2 default null, pGroSpan number default null
                    , pOneBuilding varchar2 default null, pRomBalance varchar2 default null) return varchar2 is
    type tSet   is table of number index by varchar2(40);
    type tDates is table of date   index by pls_integer;
    type tNums  is table of number index by pls_integer;
    busy      tSet;     -- 'G'||k group, 'H'||k day off (hour 0 - the whole day), 'L<id>#'||k lecturer, 'R<id>#'||k room
    usedDay   tSet;     -- days with a proposed meeting of this item
    dayHrs    tSet;     -- hours of the item per day 'yyyymmdd' (existing classes + proposal)
    weekHrs   tSet;     -- hours of the item per week (Monday 'yyyymmdd')
    baseDay   tSet;     -- existing classes of the item only
    baseWeek  tSet;
    dur       tSet;     -- hours of a row of the grid
    lecDay    tDates;   -- lecture classes of the subject and the group (pMinLecPct), in the order of day and hour
    lecHour   tNums;
    lecDur    tNums;
    lecCnt    pls_integer := 0;
    lecNeed   number := 0;    -- lecture hours required before a class
    lecCands  tNums;          -- lecturers to choose from (pLecMode)
    lecN      pls_integer := 0;
    romCands  tNums;          -- rooms to choose from (pRomId or pRomMode)
    romN      pls_integer := 0;
    vItem     spl_items%rowtype;
    vPer      periods%rowtype;
    vSub      subjects%rowtype;
    vLec      number;
    vCurLec   number;   -- lecturer of the current pass
    vFitRom   number;   -- room found by fits
    vLeft     number;   -- hours still to be covered by the proposal
    vTotal    number;
    vRes      varchar2(4000);
    vBestRes  varchar2(4000);
    vBestLeft number;
    vNote     varchar2(400);
    vMeeting  number := 0;
    vFrom     number;
    vTo       number;
    vBlock    number;
    vDays     varchar2(7);
    vWeeks    varchar2(400);
    vOrder    varchar2(7);
    vDayPos   varchar2(10) := upper(nvl(pDayPos, 'ANY'));
    vSemPos   varchar2(10) := upper(nvl(pSemPos, 'ANY'));
    vGroIds   varchar2(4000);
    vIsLecture number;
    vLecTotal number;
    vTooLong  boolean := false;
    cands     tDates;
    vGroSize  number := 0;      -- people of the group (capacity of rooms), 0 - no check
    vRomName  varchar2(200);
    vRomCap   number;
    itemDays  tSet;             -- days with classes of the item already in the timetable (min days between meetings)
    vMinGap   number;
    vHasPrefs boolean := false;
    vBestLec  number;
    vPlan     periods%rowtype;   -- pPlanPerId
    vWeeksFrom date;             -- weeks of vWeeks counted from the Monday of this date
    vItemFrom date;              -- dates of the period of the item (lectures, classes of the item)
    vItemTo   date;
    vFixRom   number;            -- one room for all terms (null - for each term the first free room)
    vLecWeek  boolean := false;
    vForName  varchar2(200);
    vForAbbr  varchar2(200);
    vPerm     varchar2(100);       -- ' (z uprawnieniami)' in the messages
    cW_NEWDAY  constant number := 4;   -- cost of a day without classes of the group (a single meeting in a day) = 4 hours of gaps
    exN       pls_integer := 0;  -- pTogether: items planned in parallel
    exItem    tNums;
    exGro     tNums;
    exLec     tNums;
    exRom     tNums;             -- rooms of the term (why)
    lecDaySet tSet;              -- days with a lecture of the subject (pLecDay)
    vPerDays  varchar2(7);       -- days of the week shown in the period (pFreeDay)
    vScore    number := 0;       -- cost of the proposal
    vFixedH   number;            -- pSameHour: the hour of the first day of the week
    adjSet    tSet;              -- pAdjItem: 'A'||k(day, row) -> room of the class (0 - none)
    type tStr is table of varchar2(200) index by varchar2(40);
    bldOf     tStr;              -- room id -> building key
    nbRom     tStr;              -- 'G'||k / 'L<lec>#'||k -> room ids of the classes of the group / lecturer (comma separated)
    lecWeekFirst tSet;           -- week (Monday 'yyyymmdd') -> first lecture of the week (days from 2000-01-01 x 100 + row)
    why_      tSet;             -- reason -> number of rejected terms (the note of PART)
    extOk     tSet;             -- planner_utils_ext.before_insert_classes: 'yyyymmdd#row#lecturer#room' -> 1 allowed / 0 not
    cW_GAP     constant number := 1;   -- cost of an empty hour of the group between its classes
    cW_NOTPREF constant number := 3;   -- cost of a row not preferred (RES_HINTS ratio -999)
    cW_PREF    constant number := 1;   -- bonus of a row preferred (RES_HINTS ratio 999)
    cW_LECGAP  constant number := 1;   -- cost of a new empty hour of the lecturer between his classes
    cLONGDAY   constant number := 8;   -- a long day of the group (hours) ...
    cW_LONG    constant number := 4;   -- ... cost of each hour of the meeting over it
    cW_SPREAD  constant number := 3;   -- BEST: cost of each hour of the item in a week over its share of the weeks

    function k (d date, h number) return varchar2 is begin return to_char(d, 'yyyymmdd')||'#'||h; end;
    function weekday (d date) return number is begin return trunc(d) - trunc(d, 'IW') + 1; end;   -- 1 = Monday
    function wk (d date) return varchar2 is begin return to_char(trunc(d, 'IW'), 'yyyymmdd'); end;
    function num (s tSet, i varchar2) return number is begin if s.exists(i) then return s(i); end if; return 0; end;
    function fmt (n number) return varchar2 is
    begin return to_char(n, 'FM99990.0999', 'NLS_NUMERIC_CHARACTERS=''.,'''); end;

    -- ids and their excluded resources (planner_utils.get_excluded_res_ids), comma separated
    function withExcluded (pId number) return varchar2 is
      v varchar2(4000);
    begin
      if pId is null then return null; end if;
      begin
        execute immediate 'select planner_utils.get_excluded_res_ids(:p) from dual' into v using to_char(pId);
      exception when others then v := null;
      end;
      v := trim(both ',' from replace(replace(v, ';', ','), ' ', ''));
      return to_char(pId) || case when v is not null then ','||v end;
    end;

    procedure loadBusy (pTable varchar2, pCol varchar2, pIds varchar2, pPrefix varchar2) is
      c sys_refcursor;
      v varchar2(30);
    begin
      if pIds is null then return; end if;
      open c for 'select distinct to_char(day, ''yyyymmdd'')||''#''||hour from '||pTable||
                 ' where no_conflict_flag is null and day between :a and :b and '||pCol||' in ('||pIds||')'
                 using vPer.date_from, vPer.date_to;
      loop
        fetch c into v;
        exit when c%notfound;
        busy(pPrefix||v) := 1;
      end loop;
      close c;
    end;

    function hours (h number) return number is
      s number := 0;
    begin
      for x in h .. h + vBlock - 1 loop
        s := s + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end;
      end loop;
      return s;
    end;

    -- lecture hours of the subject before the row h of day d
    function lecBefore (d date, h number) return number is
      s number := 0;
    begin
      for i in 1 .. lecCnt loop
        exit when lecDay(i) > trunc(d) or (lecDay(i) = trunc(d) and lecHour(i) >= h);
        s := s + lecDur(i);
      end loop;
      return s;
    end;

    -- hours of the rows of day d with a key prefix (the classes of the group 'G' / the lecturer 'L<id>#')
    function dayHours (d date, pPrefix varchar2) return number is
      s number := 0;
    begin
      for x in 1 .. vPer.hours_per_day loop
        if busy.exists(pPrefix||k(d, x)) then s := s + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end; end if;
      end loop;
      return s;
    end;

    -- the next row (dir -1 before, +1 after); 0 - none. The rows hidden in the period (ATTRIBS_15) are only the view of
    -- the grid - not used in planning (a break - a reservation of the kind "przerwa")
    function nextRow (x number, dir number) return number is
    begin
      if x + dir between 1 and vPer.hours_per_day then return x + dir; end if;
      return 0;
    end;

    -- the room rom fits the buildings of the classes of the group / lecturer directly before and after (pOneBuilding)
    function sameBuilding (d date, h number, rom number) return boolean is
      b varchar2(200);
      function okAt (x number) return boolean is
        v varchar2(4000);
        i number;
        id varchar2(40);
      begin
        if x = 0 then return true; end if;
        v := case when nbRom.exists('G'||k(d, x)) then nbRom('G'||k(d, x)) end ||','||
             case when vCurLec is not null and nbRom.exists('L'||vCurLec||'#'||k(d, x)) then nbRom('L'||vCurLec||'#'||k(d, x)) end;
        i := 1;
        loop
          id := regexp_substr(v, '[^,]+', 1, i);
          exit when id is null;
          if bldOf.exists(id) and bldOf(id) <> b then return false; end if;
          i := i + 1;
        end loop;
        return true;
      end;
    begin
      if upper(pOneBuilding) <> 'Y' or pOneBuilding is null or rom is null or not bldOf.exists(to_char(rom)) then return true; end if;
      b := bldOf(to_char(rom));
      return okAt(nextRow(h, -1)) and okAt(nextRow(h + vBlock - 1, 1));
    end;

    -- the rules of the school (planner_utils_ext.before_insert_classes) for the rows h .. h+block-1 of day d with the
    -- lecturer vCurLec and the room rom: false, an error or another day (pday is in out) - not allowed. Cached
    function extAllows (d date, h number, rom number) return boolean is
      key varchar2(100);
      vd  date;
      r   boolean;
    begin
      for x in h .. h + vBlock - 1 loop
        key := k(d, x)||'#'||vCurLec||'#'||rom;
        if not extOk.exists(key) then
          vd := d;
          begin
            r := planner_utils_ext.before_insert_classes(vd, x, 100, vItem.sub_id, vItem.for_id, user,
                                                         to_char(vCurLec), to_char(vItem.gro_id), to_char(rom));
            extOk(key) := case when r and vd = d then 1 else 0 end;
          exception
            when others then extOk(key) := 0;
          end;
        end if;
        if extOk(key) = 0 then return false; end if;
      end loop;
      return true;
    end;

    -- why the meeting (rows h .. h+block-1) does not fit on day d (null - it fits; vFitRom - the first free room):
    -- U meeting of the item that day, D day of the week, W hidden week, H day off, O out of the hours, G group, L lecturer,
    -- P position in the day, A days between meetings, M/T max hours of the item per day / week, X/Y max hours of the
    -- group / the lecturer per day, K lectures before, V the lecture of the week later, J not next to the classes of
    -- pAdjItem, Q the day of the group too long, C another building directly before / after, R no free room,
    -- E the rules of the school (planner_utils_ext)
    function why (d date, h number) return varchar2 is
      w   number;
      ok  boolean;
    begin
      vFitRom := null;
      if usedDay.exists(to_char(d, 'yyyymmdd')) then return 'U'; end if;
      if substr(vDays, weekday(d), 1) <> '+' then return 'D'; end if;
      -- hidden weeks of the period (ATTRIBS_13, like the week visibility window: weeks from the Monday of DATE_FROM)
      if vWeeks is not null then
        w := (trunc(d, 'IW') - trunc(vWeeksFrom, 'IW')) / 7;
        if substr(vWeeks, mod(w, length(vWeeks)) + 1, 1) = '-' then return 'W'; end if;
      end if;
      if busy.exists('H'||k(d, 0)) then return 'H'; end if;
      for x in h .. h + vBlock - 1 loop
        if x > vTo then return 'O'; end if;
        if busy.exists('H'||k(d, x)) then return 'H'; end if;
      end loop;
      for x in h .. h + vBlock - 1 loop
        if busy.exists('G'||k(d, x)) then return 'G'; end if;
      end loop;
      if vCurLec is not null then
        for x in h .. h + vBlock - 1 loop
          if busy.exists('L'||vCurLec||'#'||k(d, x)) then return 'L'; end if;
        end loop;
      end if;
      -- always at the beginning / at the end of the day of the group
      if vDayPos = 'START' then
        for x in 1 .. h - 1 loop
          if busy.exists('G'||k(d, x)) then return 'P'; end if;
        end loop;
      elsif vDayPos = 'END' then
        for x in h + vBlock .. vPer.hours_per_day loop
          if busy.exists('G'||k(d, x)) then return 'P'; end if;
        end loop;
      end if;
      for j in 1 .. vMinGap - 1 loop
        if usedDay.exists(to_char(d - j, 'yyyymmdd')) or usedDay.exists(to_char(d + j, 'yyyymmdd'))
        or itemDays.exists(to_char(d - j, 'yyyymmdd')) or itemDays.exists(to_char(d + j, 'yyyymmdd')) then return 'A'; end if;
      end loop;
      -- max days from the nearest meeting of the item (when the item has meetings)
      if pMaxGapDays > 0 and (usedDay.count > 0 or itemDays.count > 0) then
        ok := false;
        for j in 0 .. round(pMaxGapDays) loop
          if usedDay.exists(to_char(d - j, 'yyyymmdd')) or usedDay.exists(to_char(d + j, 'yyyymmdd'))
          or itemDays.exists(to_char(d - j, 'yyyymmdd')) or itemDays.exists(to_char(d + j, 'yyyymmdd')) then ok := true; exit; end if;
        end loop;
        if not ok then return 'Z'; end if;
      end if;
      -- lunch break: at least one row from .. to free for the group
      if pBreakFrom > 0 and pBreakTo >= pBreakFrom then
        ok := false;
        for x in pBreakFrom .. pBreakTo loop
          if not busy.exists('G'||k(d, x)) and not (x between h and h + vBlock - 1) then ok := true; exit; end if;
        end loop;
        if not ok then return 'B'; end if;
      end if;
      if pMaxDay  > 0 and num(dayHrs, to_char(d, 'yyyymmdd')) + hours(h) > pMaxDay  + 0.0001 then return 'M'; end if;
      if pMaxWeek > 0 and num(weekHrs, wk(d))                + hours(h) > pMaxWeek + 0.0001 then return 'T'; end if;
      if pGroMaxDay > 0 and dayHours(d, 'G') + hours(h) > pGroMaxDay + 0.0001 then return 'X'; end if;
      if pLecMaxDay > 0 and vCurLec is not null and dayHours(d, 'L'||vCurLec||'#') + hours(h) > pLecMaxDay + 0.0001 then return 'Y'; end if;
      if lecNeed > 0 and lecBefore(d, h) < lecNeed - 0.0001 then return 'K'; end if;
      if vLecWeek and lecWeekFirst.exists(wk(d)) then
        if (trunc(d) - date '2000-01-01') * 100 + h <= lecWeekFirst(wk(d)) then return 'V'; end if;
      end if;
      -- the day of a lecture (a subject without lectures - no condition)
      if lecCnt > 0 and upper(pLecDay) = 'SAME' and not lecDaySet.exists(to_char(d, 'yyyymmdd')) then return 'S'; end if;
      if lecCnt > 0 and upper(pLecDay) = 'OTHER' and lecDaySet.exists(to_char(d, 'yyyymmdd')) then return 'N'; end if;
      -- the group keeps a day without classes in the week: not the last free day
      if upper(pFreeDay) = 'Y' and dayHours(d, 'G') = 0 then
        w := 0;
        for i in 0 .. 6 loop
          if trunc(d, 'IW') + i <> trunc(d) and trunc(d, 'IW') + i between vPer.date_from and vPer.date_to
             and substr(vPerDays, i + 1, 1) = '+' and dayHours(trunc(d, 'IW') + i, 'G') = 0
             and not usedDay.exists(to_char(trunc(d, 'IW') + i, 'yyyymmdd')) then
            w := w + 1;
          end if;
        end loop;
        if w = 0 then return 'F'; end if;
      end if;
      -- the same hour on the next days of the week
      if upper(pSameHour) = 'Y' and vFixedH is not null and h <> vFixedH then return 'O'; end if;
      -- directly after / before the classes of another item
      if pAdjItem is not null then
        if not (upper(nvl(pAdjMode, 'ANY')) in ('AFTER', 'ANY') and nextRow(h, -1) > 0 and adjSet.exists('A'||k(d, nextRow(h, -1)))
             or upper(nvl(pAdjMode, 'ANY')) in ('BEFORE', 'ANY') and nextRow(h + vBlock - 1, 1) > 0
                and adjSet.exists('A'||k(d, nextRow(h + vBlock - 1, 1)))) then return 'J'; end if;
      end if;
      -- the day of the group: from the first to the last class at most pGroSpan hours
      if pGroSpan > 0 then
        declare
          f number; l number; sp number := 0;
        begin
          for x in 1 .. vPer.hours_per_day loop
            if busy.exists('G'||k(d, x)) or x between h and h + vBlock - 1 then
              if f is null then f := x; end if;
              l := x;
            end if;
          end loop;
          for x in f .. l loop sp := sp + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end; end loop;
          if sp > pGroSpan + 0.0001 then return 'Q'; end if;
        end;
      end if;
      -- items in parallel: their groups and lecturers free
      for j in 1 .. exN loop
        for x in h .. h + vBlock - 1 loop
          if busy.exists('E'||j||'#'||k(d, x)) then return 'G'; end if;
          if exLec(j) is not null and (exLec(j) = vCurLec or busy.exists('L'||exLec(j)||'#'||k(d, x))) then return 'L'; end if;
        end loop;
      end loop;
      if vFixRom is not null then
        for x in h .. h + vBlock - 1 loop
          if busy.exists('R'||vFixRom||'#'||k(d, x)) then return 'R'; end if;
        end loop;
        if not sameBuilding(d, h, vFixRom) then return 'C'; end if;
        vFitRom := vFixRom;
      elsif romN > 0 then
        w := 0;   -- rooms rejected because of the building
        -- the room of the adjacent classes (pAdjItem) first, then the list
        for ps in 1 .. 2 loop
          for r in 1 .. romN loop
            ok := true;
            if ps = 1 then
              ok := pAdjItem is not null and (
                    nextRow(h, -1) > 0 and adjSet.exists('A'||k(d, nextRow(h, -1))) and adjSet('A'||k(d, nextRow(h, -1))) = romCands(r)
                 or nextRow(h + vBlock - 1, 1) > 0 and adjSet.exists('A'||k(d, nextRow(h + vBlock - 1, 1)))
                    and adjSet('A'||k(d, nextRow(h + vBlock - 1, 1))) = romCands(r));
            end if;
            if ok then
              for x in h .. h + vBlock - 1 loop
                if busy.exists('R'||romCands(r)||'#'||k(d, x)) then ok := false; exit; end if;
              end loop;
            end if;
            if ok and not sameBuilding(d, h, romCands(r)) then ok := false; w := w + 1; end if;
            if ok then vFitRom := romCands(r); exit; end if;
          end loop;
          exit when vFitRom is not null;
        end loop;
        if vFitRom is null then return case when w > 0 then 'C' else 'R' end; end if;
      end if;
      -- items in parallel: each in another free room of the list
      if romN > 0 then
        for j in 1 .. exN loop
          exRom(j) := null;
          for r in 1 .. romN loop
            ok := romCands(r) <> nvl(vFitRom, -1);
            for jj in 1 .. j - 1 loop
              if exRom(jj) = romCands(r) then ok := false; end if;
            end loop;
            if ok then
              for x in h .. h + vBlock - 1 loop
                if busy.exists('R'||romCands(r)||'#'||k(d, x)) then ok := false; exit; end if;
              end loop;
            end if;
            if ok then exRom(j) := romCands(r); exit; end if;
          end loop;
          if exRom(j) is null then return 'R'; end if;
        end loop;
      end if;
      if not extAllows(d, h, vFitRom) then return 'E'; end if;
      return null;
    end;

    function fits (d date, h number) return boolean is
    begin
      return why(d, h) is null;
    end;

    -- empty rows between the classes of the group on day d with the meeting h .. h+block-1 (hours)
    function gaps (d date, h number) return number is
      f number;
      l number;
      s number := 0;
      function occ (x number) return boolean is
      begin return (x between h and h + vBlock - 1) or busy.exists('G'||k(d, x)); end;
    begin
      for x in 1 .. vPer.hours_per_day loop
        if occ(x) then
          if f is null then f := x; end if;
          l := x;
        end if;
      end loop;
      for x in f .. l loop
        if not occ(x) then
          s := s + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end;
        end if;
      end loop;
      return s;
    end;

    -- cost of the term: gaps of the group, preferred terms of the lecturer, the group and the room (the lower the better);
    -- after fits / why (vFitRom - the room of the term)
    function cost (d date, h number) return number is
      c number;
      gh number;
      function pref (pResId number, x number) return number is
        v varchar2(40) := 'P'||pResId||'#'||k(d, x);
      begin
        if pResId is null or not busy.exists(v) then return 0; end if;
        if busy(v) < 0 then return -busy(v) / 999 * cW_NOTPREF; end if;
        return -busy(v) / 999 * cW_PREF;
      end;
      -- empty hours of the lecturer between his classes on day d, with the meeting (pWith) or without
      function lecGaps (pWith boolean) return number is
        f number; l number; s number := 0;
        function occ (x number) return boolean is
        begin return (pWith and x between h and h + vBlock - 1) or busy.exists('L'||vCurLec||'#'||k(d, x)); end;
      begin
        for x in 1 .. vPer.hours_per_day loop
          if occ(x) then if f is null then f := x; end if; l := x; end if;
        end loop;
        if f is null then return 0; end if;
        for x in f .. l loop
          if not occ(x) then s := s + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end; end if;
        end loop;
        return s;
      end;
    begin
      c := gaps(d, h) * cW_GAP;
      gh := dayHours(d, 'G');
      if gh = 0 then c := c + cW_NEWDAY; end if;
      -- a long day of the group: the hours of the meeting over cLONGDAY
      if gh + hours(h) > cLONGDAY then c := c + (gh + hours(h) - greatest(cLONGDAY, gh)) * cW_LONG; end if;
      -- new gaps of the lecturer
      if vCurLec is not null then c := c + (lecGaps(true) - lecGaps(false)) * cW_LECGAP; end if;
      if vHasPrefs then
        for x in h .. h + vBlock - 1 loop
          c := c + pref(vCurLec, x) + pref(vItem.gro_id, x) + pref(vFitRom, x);
        end loop;
      end if;
      return c;
    end;

    -- the meeting h .. h+block-1 on day d. The last meeting: only the rows still needed (e.g. 3 hours left, 2 hours
    -- in a row: 2 + 1 - not more hours than planned). The whole meeting or nothing (the result too long - vTooLong)
    procedure take (d date, h number) is
      e     varchar2(32767);
      taken number := 0;
      hx    number;
    begin
      if not fits(d, h) then return; end if;   -- sets vFitRom, exRom
      for x in h .. h + vBlock - 1 loop
        exit when vLeft - taken <= 0.0001;
        hx := case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end;
        e := e || '|'||to_char(d, 'yyyy-mm-dd')||';'||x||';'||fmt(hx)||';'||(vMeeting + 1)||';'||vCurLec||';'||vFitRom;
        for j in 1 .. exN loop
          e := e || '|'||to_char(d, 'yyyy-mm-dd')||';'||x||';'||fmt(hx)||
               ';'||(vMeeting + 1)||';'||exLec(j)||';'||case when romN > 0 then exRom(j) end||';'||exItem(j);
        end loop;
        taken := taken + hx;
      end loop;
      if taken = 0 then return; end if;
      if nvl(length(vRes), 0) + length(e) > 3900 then vTooLong := true; return; end if;
      vScore := vScore + cost(d, h);
      vMeeting := vMeeting + 1;
      usedDay(to_char(d, 'yyyymmdd')) := 1;
      dayHrs(to_char(d, 'yyyymmdd')) := num(dayHrs, to_char(d, 'yyyymmdd')) + taken;
      weekHrs(wk(d)) := num(weekHrs, wk(d)) + taken;
      vRes := vRes || e;
      vLeft := vLeft - taken;
    end;

    -- rows of the day: from the beginning, from the end when the class must be at the end of the day
    function row (i number) return number is
    begin
      if vDayPos = 'END' then return vTo - vBlock + 1 - (i - vFrom); end if;
      return i;
    end;

    -- the first free terms, days of the week in the order vOrder (one pass per day of the week, or one pass - any day);
    -- from the end of the period when the class must be at the end of the semester
    -- the terms with the lowest cost in the whole period (fewest gaps of the group, preferred terms), the earliest of equal
    -- ones; one meeting per day. The candidates and their costs are computed once, then taken from the cheapest
    procedure best_all is
      type tDates2 is table of date index by pls_integer;
      cd tDates2;
      ch tNums;
      cc tNums;
      cu tNums;
      n pls_integer := 0;
      bi pls_integer;
      d date;
      wks tSet;          -- weeks with candidates
      vShare number;     -- hours of the item per week: its share of the weeks (rounded up to meetings)
      eff number; bEff number;
    begin
      d := vPer.date_from;
      while d <= vPer.date_to loop
        if substr(vDays, weekday(d), 1) = '+' then
          for i in vFrom .. vTo - vBlock + 1 loop
            if fits(d, row(i)) then
              n := n + 1; cd(n) := d; ch(n) := row(i); cc(n) := cost(d, row(i)); cu(n) := 0;
            end if;
          end loop;
        end if;
        d := d + 1;
      end loop;
      -- spread over the semester: the hours of the item in a week (the classes in the timetable and the proposed ones) over
      -- its share of the weeks cost more - not all meetings in the first weeks
      for i in 1 .. n loop wks(wk(cd(i))) := 1; end loop;
      if n > 0 then vShare := ceil(vTotal / wks.count / hours(ch(1))) * hours(ch(1)); end if;
      while vLeft > 0 and not vTooLong loop
        bi := null;
        for i in 1 .. n loop
          if cu(i) = 0 then
            eff := cc(i) + greatest(num(weekHrs, wk(cd(i))) + hours(ch(i)) - vShare, 0) * cW_SPREAD;
            if bi is null or eff < bEff - 0.0001 then bi := i; bEff := eff; end if;
          end if;
        end loop;
        exit when bi is null;
        cu(bi) := 1;
        if fits(cd(bi), ch(bi)) then take(cd(bi), ch(bi)); end if;
      end loop;
    end;

    procedure first_free is
      d date;
      g number;
      bestG number;
      bestH number;
    begin
      for p in 1 .. length(vOrder) loop
        d := case when vSemPos = 'END' then vPer.date_to else vPer.date_from end;
        while d between vPer.date_from and vPer.date_to and vLeft > 0 and not vTooLong loop
          if substr(vOrder, p, 1) = '0' or weekday(d) = to_number(substr(vOrder, p, 1)) then
            -- the row with the lowest cost (the first one of equal ones)
            bestG := null;
            bestH := null;
            for i in vFrom .. vTo - vBlock + 1 loop
              if fits(d, row(i)) then
                g := cost(d, row(i));
                if bestG is null or g < bestG - 0.0001 then bestG := g; bestH := row(i); end if;
                exit when g = 0 and not vHasPrefs;
              end if;
            end loop;
            if bestH is not null then take(d, bestH); end if;
          end if;
          d := d + case when vSemPos = 'END' then -1 else 1 end;
        end loop;
        exit when vLeft <= 0 or vTooLong;
      end loop;
    end;

    -- the same day of the week and hour every week. The day of the week and the hour: the ones which cover most of the
    -- hours (enough free weeks), then the lowest cost per week (gaps of the group, a day without other classes of the
    -- group, preferred terms), the earliest of equal ones (the latest at the end of the day). The day of the week given
    -- (pWeekday) - the days in the order vOrder. When the day is not enough, all its free weeks are taken and the next
    -- day of the week is chosen (e.g. Mondays, then also Thursdays). The weeks: spread evenly over the period, the first
    -- weeks (the beginning of the semester) or the last weeks (the end of the semester). Still not enough - the first
    -- free terms.
    procedure even is
      d date;
      n number;
      need number;
      bestN number; bestH number; bestP number;
      best tDates;
      g number;
      useN number;
      bestUse number;
      bestG number;
      vOrdered boolean := nvl(pWeekday, 0) between 1 and 7;
      vUsedP varchar2(20) := '#';
    begin
      for pass in 1 .. length(vOrder) loop
        bestN := 0;
        bestUse := 0;
        bestG := null;
        bestP := null;
        for p in 1 .. length(vOrder) loop
          if (vOrdered and p = pass) or (not vOrdered and instr(vUsedP, '#'||p||'#') = 0) then
            for i in vFrom .. vTo - vBlock + 1 loop
              cands.delete;
              n := 0;
              g := 0;
              d := vPer.date_from;
              while d <= vPer.date_to loop
                if weekday(d) = to_number(substr(vOrder, p, 1)) and fits(d, row(i)) then
                  n := n + 1; cands(n) := d;
                  g := g + cost(d, row(i));
                end if;
                d := d + 1;
              end loop;
              -- the hour which covers most of the hours (enough weeks), then the lowest cost per week
              if n > 0 and not (upper(pSameHour) = 'Y' and vFixedH is not null and row(i) <> vFixedH) then
                useN := least(n, ceil(vLeft / hours(row(i))));
                if useN > bestUse or (useN = bestUse and g / n < bestG - 0.0001) then
                  bestUse := useN; bestG := g / n; bestN := n; bestH := row(i); best := cands; bestP := p;
                end if;
              end if;
            end loop;
          end if;
        end loop;
        exit when bestP is null and not vOrdered;
        if bestP is not null then vUsedP := vUsedP || bestP || '#'; end if;
        if bestN > 0 then
          if vFixedH is null then vFixedH := bestH; end if;   -- pSameHour
          need := least(ceil(vLeft / hours(bestH)), bestN);
          for i in 0 .. need - 1 loop
            exit when vLeft <= 0 or vTooLong;
            if    vSemPos = 'START' then take(best(i + 1), bestH);
            elsif vSemPos = 'END'   then take(best(bestN - need + 1 + i), bestH);
            else                         take(best(floor(i * bestN / need) + 1), bestH);
            end if;
          end loop;
        end if;
        exit when vLeft <= 0 or vTooLong;
      end loop;
      if vLeft > 0 and not vTooLong then first_free; end if;
    end;

    -- why not all hours were covered: the terms of the chosen days and hours which are still free of this item,
    -- rejected for each reason (share), the most frequent reasons first
    procedure explain is
      d date;
      r varchar2(1);
      n number := 0;
      t varchar2(1);
      bestK varchar2(1);
      txt varchar2(1000);
      function label (c varchar2) return varchar2 is
      begin
        return case c when 'W' then 'tydzień wyłączony w okresie' when 'H' then 'dzień wolny'
                      when 'G' then 'grupa ma zajęcia' when 'L' then 'wykładowca ma zajęcia'
                      when 'P' then 'położenie w dniu' when 'A' then 'odstęp między spotkaniami'
                      when 'M' then 'limit godzin dziennie' when 'T' then 'limit godzin tygodniowo'
                      when 'X' then 'limit godzin grupy dziennie' when 'Y' then 'limit godzin wykładowcy dziennie'
                      when 'K' then 'za mało wykładów wcześniej' when 'V' then 'wykład później w tym tygodniu'
                      when 'Z' then 'za duży odstęp od pozostałych spotkań' when 'B' then 'przerwa obiadowa grupy'
                      when 'S' then 'dzień bez wykładu' when 'N' then 'dzień z wykładem'
                      when 'F' then 'ostatni wolny dzień grupy w tygodniu'
                      when 'J' then 'nie obok zajęć wybranej pozycji' when 'Q' then 'za długi dzień grupy'
                      when 'C' then 'inny budynek bezpośrednio przed lub po'
                      when 'R' then 'brak wolnej sali' when 'E' then 'ograniczenia uczelni (planner_utils_ext)' else c end;
      end;
    begin
      why_.delete;
      d := vPer.date_from;
      while d <= vPer.date_to loop
        if substr(vDays, weekday(d), 1) = '+' and not usedDay.exists(to_char(d, 'yyyymmdd')) then
          for h in vFrom .. vTo - vBlock + 1 loop
            r := why(d, h);
            if r is not null and r not in ('U', 'D', 'O') then
              why_(r) := num(why_, r) + 1;
              n := n + 1;
            end if;
          end loop;
        end if;
        d := d + 1;
      end loop;
      if n = 0 then
        -- every chosen day already has a meeting of the item (one meeting per day)
        vNote := trim(vNote || ' Dlaczego brakuje terminów: każdy wybrany dzień ma już spotkanie (jedno spotkanie dziennie) - '||
                 'zaznacz więcej dni tygodnia, zwiększ liczbę godzin pod rząd albo zmień okres.');
        return;
      end if;
      -- the reasons by frequency (at most 5)
      for i in 1 .. 5 loop
        bestK := null;
        t := why_.first;
        while t is not null loop
          if bestK is null or why_(t) > why_(bestK) then bestK := t; end if;
          t := why_.next(t);
        end loop;
        exit when bestK is null;
        txt := txt || case when txt is not null then ', ' end || label(bestK) || ' ' || round(why_(bestK) * 100 / n) || '%';
        why_.delete(bestK);
      end loop;
      vNote := trim(vNote || ' Dlaczego brakuje terminów (odrzucone terminy w wybranych dniach i godzinach): ' || txt || '.');
    end;

    procedure run1;

    -- one proposal for the lecturer vCurLec: more rooms to choose from - one room for all terms first (the first one
    -- which covers all hours), otherwise for each term the first free room
    procedure run is
    begin
      vFixRom := null;
      if romN > 1 and exN = 0 then
        for r in 1 .. least(romN, 8) loop
          vFixRom := romCands(r);
          run1;
          if vLeft <= 0 then return; end if;
        end loop;
        vFixRom := null;
      end if;
      run1;
    end;

    procedure run1 is
    begin
      vRes := null;
      vLeft := vTotal;
      vMeeting := 0;
      vTooLong := false;
      usedDay.delete;
      dayHrs := baseDay;
      weekHrs := baseWeek;
      vScore := 0;
      vFixedH := null;
      if upper(pMode) = 'EVEN' then even; elsif upper(pMode) = 'BEST' then best_all; else first_free; end if;
    end;
begin
    begin
      select * into vItem from spl_items where id = pItemId;
      select * into vPer from periods where id = vItem.per_id;
      select * into vSub from subjects where id = vItem.sub_id;
    exception
      when no_data_found then return 'ERR;Nie znaleziono pozycji planu';
    end;
    vTotal := greatest(nvl(vItem.planned_hours, 0) - scheduled_hours_now(pItemId), 0);
    if vTotal <= 0 then return 'DONE;0;0'; end if;
    vLec   := nvl(pLecId, vItem.lec_id);
    vBlock := greatest(nvl(pBlock, 1), 1);
    vFrom  := greatest(nvl(pHourFrom, 1), 1);
    vTo    := least(nvl(pHourTo, vPer.hours_per_day), vPer.hours_per_day);
    vDays  := nvl(vPer.show_mon,'+')||nvl(vPer.show_tue,'+')||nvl(vPer.show_wed,'+')||nvl(vPer.show_thu,'+')||
              nvl(vPer.show_fri,'+')||nvl(vPer.show_sat,'+')||nvl(vPer.show_sun,'+');
    -- days of the week chosen by the user ('+' / '-', Monday first)
    if pDays is not null then
      for i in 1 .. 7 loop
        if nvl(substr(pDays, i, 1), '+') <> '+' then vDays := substr(vDays, 1, i - 1)||'-'||substr(vDays, i + 1); end if;
      end loop;
    end if;
    if instr(vDays, '+') = 0 then return 'ERR;Zaznacz przynajmniej jeden dzień tygodnia'; end if;
    vPerDays := nvl(vPer.show_mon,'+')||nvl(vPer.show_tue,'+')||nvl(vPer.show_wed,'+')||nvl(vPer.show_thu,'+')||
                nvl(vPer.show_fri,'+')||nvl(vPer.show_sat,'+')||nvl(vPer.show_sun,'+');
    vWeeks  := vPer.attribs_13;
    vWeeksFrom := vPer.date_from;
    vItemFrom := vPer.date_from;
    vItemTo   := vPer.date_to;
    -- the weeks (and days of the week, days off) of another period, e.g. "2025Z_parzyste"; the common dates
    if pPlanPerId is not null and pPlanPerId <> vPer.id then
      begin
        select * into vPlan from periods where id = pPlanPerId;
      exception
        when no_data_found then return 'ERR;Nie znaleziono okresu';
      end;
      vPer.date_from := greatest(vPer.date_from, vPlan.date_from);
      vPer.date_to   := least(vPer.date_to, vPlan.date_to);
      if vPer.date_from > vPer.date_to then return 'ERR;Okres '||vPlan.name||' nie ma wspólnych dat z okresem pozycji'; end if;
      vWeeks := vPlan.attribs_13;
      vWeeksFrom := vPlan.date_from;
      for i in 1 .. 7 loop
        if nvl(case i when 1 then vPlan.show_mon when 2 then vPlan.show_tue when 3 then vPlan.show_wed when 4 then vPlan.show_thu
                      when 5 then vPlan.show_fri when 6 then vPlan.show_sat else vPlan.show_sun end, '+') <> '+' then
          vDays := substr(vDays, 1, i - 1)||'-'||substr(vDays, i + 1);
        end if;
      end loop;
      if instr(vDays, '+') = 0 then return 'ERR;W okresie '||vPlan.name||' nie ma wybranych dni tygodnia'; end if;
    end if;
    if nvl(upper(pCheckCap), 'Y') = 'Y' then
      select nvl(max(number_of_peoples), 0) into vGroSize from groups where id = vItem.gro_id;
    end if;
    if nvl(pWeekday, 0) between 1 and 7 then
      vOrder := '';
      for i in 0 .. 6 loop vOrder := vOrder || to_char(mod(pWeekday - 1 + i, 7) + 1); end loop;
    else
      vOrder := case when upper(pMode) = 'EVEN' then '1234567' else '0' end;
    end if;

    for g in (select no, nvl(duration, 1) duration from grids where no between 1 and vPer.hours_per_day) loop
      dur(to_char(g.no)) := g.duration;
    end loop;
    vGroIds := withExcluded(vItem.gro_id);
    select max(name), max(abbreviation) into vForName, vForAbbr from forms where id = vItem.for_id;
    if pPlaId is not null then vPerm := ' (z uprawnieniami)'; end if;
    loadBusy('gro_cla', 'gro_id', vGroIds, 'G');
    -- days off of the period, classes not allowed (hour empty - the whole day)
    for hd in (select day, hour from holiday_days where per_id in (vPer.id, nvl(pPlanPerId, vPer.id)) and classes_allowed = '-') loop
      busy('H'||k(hd.day, nvl(hd.hour, 0))) := 1;
    end loop;

    vMinGap := greatest(nvl(round(pMinGapDays), 1), 1);
    -- hours of the item already in the timetable (max hours per day / per week, days between meetings)
    begin
      for c in (select cla.day, round(nvl(cla.fill,100)/100 * nvl(g.duration,1), gDecimalPlaces) h
                  from classes cla, grids g
                 where cla.day between vItemFrom and vItemTo
                   and g.no = cla.hour
                   and cla.for_id = vItem.for_id
                   and (   cla.sub_id = vItem.sub_id
                        or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = vItem.sub_id))
                   and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = vItem.gro_id)) loop
        baseDay(to_char(c.day, 'yyyymmdd')) := num(baseDay, to_char(c.day, 'yyyymmdd')) + c.h;
        baseWeek(wk(c.day)) := num(baseWeek, wk(c.day)) + c.h;
        itemDays(to_char(c.day, 'yyyymmdd')) := 1;
      end loop;
    end;

    -- not a lecture: at least pMinLecPct % of the lecture hours of the subject (for the group) before the class;
    -- pLecWeek - after the first lecture of the week
    if nvl(pMinLecPct, 0) > 0 or upper(pLecWeek) = 'Y' or upper(pLecDay) in ('SAME', 'OTHER') then
      vIsLecture := is_lecture(vItem.for_id);
      if vIsLecture = 0 then
        vLecWeek := upper(pLecWeek) = 'Y';
        for c in (select cla.day, cla.hour, round(nvl(cla.fill,100)/100 * nvl(g.duration,1), gDecimalPlaces) h
                    from classes cla, grids g, forms f
                   where cla.day between vItemFrom and vItemTo
                     and g.no = cla.hour
                     and f.id = cla.for_id
                     and is_lecture(f.id) = 1
                     and (   cla.sub_id = vItem.sub_id
                          or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = vItem.sub_id))
                     and exists (select 1 from gro_cla gc where gc.cla_id = cla.id
                                    and instr(','||vGroIds||',', ','||gc.gro_id||',') > 0)
                   order by cla.day, cla.hour) loop
          lecCnt := lecCnt + 1;
          lecDay(lecCnt) := c.day; lecHour(lecCnt) := c.hour; lecDur(lecCnt) := c.h;
          if not lecWeekFirst.exists(wk(c.day)) then lecWeekFirst(wk(c.day)) := (trunc(c.day) - date '2000-01-01') * 100 + c.hour; end if;
          lecDaySet(to_char(c.day, 'yyyymmdd')) := 1;
        end loop;
        -- all lecture hours: the lecture items of the plan, otherwise the lectures in the timetable
        select sum(i.planned_hours) into vLecTotal
          from spl_items i, forms f
         where i.per_id = vItem.per_id and i.gro_id = vItem.gro_id and i.sub_id = vItem.sub_id and f.id = i.for_id
           and is_lecture(f.id) = 1;
        if nvl(vLecTotal, 0) = 0 then
          vLecTotal := 0;
          for i in 1 .. lecCnt loop vLecTotal := vLecTotal + lecDur(i); end loop;
        end if;
        lecNeed := vLecTotal * nvl(pMinLecPct, 0) / 100;
        if vLecTotal = 0 then vNote := 'Przedmiot nie ma wykładów - warunek wykładów pominięto.'; end if;
      end if;
    end if;

    -- lecturers: the given one, or (no lecturer) the ones who taught the subject / with the subject in the keywords
    if vLec is null and upper(pLecMode) in ('HIST', 'KEYW') then
      if upper(pLecMode) = 'HIST' then
        for c in (select lec_id from (
                    select lc.lec_id, sum(case when cla.for_id = vItem.for_id then 1 else 0 end) same_form, count(*) cnt
                         , sum(case when cla.for_id = vItem.for_id and cla.day between vItemFrom and vItemTo then 1 else 0 end) now_cnt
                      from lec_cla lc, classes cla
                     where cla.id = lc.cla_id and cla.sub_id = vItem.sub_id and lc.lec_id > 0
                       and (pPlaId is null or lc.lec_id in (select lec_id from lec_pla where pla_id = pPlaId))
                     group by lc.lec_id
                     order by case when upper(pLecSame) = 'Y' then sign(sum(case when cla.for_id = vItem.for_id
                                   and cla.day between vItemFrom and vItemTo then 1 else 0 end)) end desc, 2 desc, 3 desc)
                   where rownum <= 30) loop
          lecN := lecN + 1; lecCands(lecN) := c.lec_id;
        end loop;
      else
        for c in (select id from (
                    select id from lecturers
                     where id > 0 and desc2 is not null
                       and (pPlaId is null or id in (select lec_id from lec_pla where pla_id = pPlaId))
                       and (   instr(upper(desc2), upper(vSub.name)) > 0
                            or (vSub.abbreviation is not null and instr(upper(desc2), upper(vSub.abbreviation)) > 0))
                     order by case when upper(pLecSame) = 'Y' then
                                (select sign(count(*)) from lec_cla lc, classes cla where lc.lec_id = lecturers.id and cla.id = lc.cla_id
                                    and cla.sub_id = vItem.sub_id and cla.for_id = vItem.for_id and cla.day between vItemFrom and vItemTo) end desc,
                              last_name, first_name)
                   where rownum <= 30) loop
          lecN := lecN + 1; lecCands(lecN) := c.id;
        end loop;
      end if;
      if lecN = 0 then
        return 'ERR;Brak wykładowców'||vPerm||' '||case when upper(pLecMode) = 'HIST' then 'prowadzących wcześniej ten przedmiot'
                                              else 'z tym przedmiotem w słowach kluczowych' end;
      end if;
      for i in 1 .. lecN loop loadBusy('lec_cla', 'lec_id', withExcluded(lecCands(i)), 'L'||lecCands(i)||'#'); end loop;
    elsif vLec is not null then
      loadBusy('lec_cla', 'lec_id', withExcluded(vLec), 'L'||vLec||'#');
    end if;

    -- rooms: the given one, or (no room) the ones used for the subject / with the subject in the keywords
    -- capacity (vGroSize > 0): only rooms with enough places, the smallest sufficient room first
    if pRomId is not null then
      if vGroSize > 0 then
        select max(name), max(nvl(attribn_01, 9999)) into vRomName, vRomCap from rooms where id = pRomId;
        if vRomCap < vGroSize then
          return 'ERR;Sala '||vRomName||' ma '||vRomCap||' miejsc, a grupa liczy '||vGroSize||
                 ' osób. Wybierz inną salę albo wyłącz sprawdzanie pojemności sal.';
        end if;
      end if;
      romN := 1; romCands(1) := pRomId;
    elsif upper(pRomMode) = 'HIST' then
      for c in (select rom_id from (
                  select rc.rom_id, sum(case when cla.for_id = vItem.for_id then 1 else 0 end) same_form, count(*) cnt
                       , max(nvl(r.attribn_01, 9999)) cap
                    from rom_cla rc, classes cla, rooms r
                   where cla.id = rc.cla_id and cla.sub_id = vItem.sub_id and r.id = rc.rom_id and r.id > 0
                     and (pRomCatId is null or r.rescat_id = pRomCatId)
                     and nvl(r.attribn_01, 9999) >= vGroSize
                     and (pPlaId is null or r.id in (select rom_id from rom_pla where pla_id = pPlaId))
                   group by rc.rom_id
                   order by case when vGroSize > 0 then max(nvl(r.attribn_01, 9999)) end, 2 desc, 3 desc)
                 where rownum <= 50) loop
        romN := romN + 1; romCands(romN) := c.rom_id;
      end loop;
      if romN = 0 then
        vNote := trim(vNote||' Brak sal'||vPerm||', w których odbywał się ten przedmiot'||
                 case when vGroSize > 0 then ' (z co najmniej '||vGroSize||' miejscami)' end||' - terminy bez sali.');
      end if;
    elsif upper(pRomMode) = 'GROUP' then
      -- rooms where the group (and its excluded groups) has most classes in the period
      for c in (select rom_id from (
                  select rc.rom_id, count(*) cnt
                    from rom_cla rc, gro_cla gc, rooms r
                   where gc.cla_id = rc.cla_id and gc.day between vItemFrom and vItemTo
                     and instr(','||vGroIds||',', ','||gc.gro_id||',') > 0
                     and r.id = rc.rom_id and r.id > 0
                     and (pRomCatId is null or r.rescat_id = pRomCatId)
                     and nvl(r.attribn_01, 9999) >= vGroSize
                     and (pPlaId is null or r.id in (select rom_id from rom_pla where pla_id = pPlaId))
                   group by rc.rom_id
                   order by 2 desc)
                 where rownum <= 50) loop
        romN := romN + 1; romCands(romN) := c.rom_id;
      end loop;
      if romN = 0 then vNote := trim(vNote||' Brak sal'||vPerm||', w których grupa ma zajęcia - terminy bez sali.'); end if;
    elsif upper(pRomMode) in ('KEYW', 'FORM') then
      -- KEYW - the subject, FORM - the form of the item (e.g. "Laboratorium") in the keywords
      for c in (select id from (
                  select id from rooms
                   where id > 0 and desc2 is not null and (pRomCatId is null or rescat_id = pRomCatId)
                     and nvl(attribn_01, 9999) >= vGroSize
                     and (pPlaId is null or id in (select rom_id from rom_pla where pla_id = pPlaId))
                     and (   upper(pRomMode) = 'KEYW'
                          and (   instr(upper(desc2), upper(vSub.name)) > 0
                               or (vSub.abbreviation is not null and instr(upper(desc2), upper(vSub.abbreviation)) > 0))
                          or upper(pRomMode) = 'FORM'
                          and (   instr(upper(desc2), upper(vForName)) > 0
                               or (vForAbbr is not null and instr(upper(desc2), upper(vForAbbr)) > 0)))
                   order by case when vGroSize > 0 then nvl(attribn_01, 9999) end, name)
                 where rownum <= 50) loop
        romN := romN + 1; romCands(romN) := c.id;
      end loop;
      if romN = 0 then
        vNote := trim(vNote||' Brak sal'||vPerm||' z '||case when upper(pRomMode) = 'FORM' then 'formą '||vForName
                                                         else 'tym przedmiotem' end||' w słowach kluczowych'||
                 case when vGroSize > 0 then ' (z co najmniej '||vGroSize||' miejscami)' end||' - terminy bez sali.');
      end if;
    end if;
    -- pRomBalance: the least used rooms first (after the capacity - the smallest sufficient room first)
    if upper(pRomBalance) = 'Y' and romN > 1 then
      declare
        type tN is table of number index by pls_integer;
        cap tN; ld tN;
        tc number; tl number; tr number;
      begin
        for i in 1 .. romN loop
          select case when vGroSize > 0 then nvl(max(attribn_01), 9999) else 0 end into cap(i) from rooms where id = romCands(i);
          select count(*) into ld(i) from rom_cla where rom_id = romCands(i) and day between vPer.date_from and vPer.date_to;
        end loop;
        for i in 2 .. romN loop
          for j in reverse 2 .. i loop
            exit when cap(j - 1) < cap(j) or cap(j - 1) = cap(j) and ld(j - 1) <= ld(j);
            tc := cap(j); cap(j) := cap(j - 1); cap(j - 1) := tc;
            tl := ld(j);  ld(j)  := ld(j - 1);  ld(j - 1)  := tl;
            tr := romCands(j); romCands(j) := romCands(j - 1); romCands(j - 1) := tr;
          end loop;
        end loop;
      end;
    end if;
    for i in 1 .. romN loop loadBusy('rom_cla', 'rom_id', withExcluded(romCands(i)), 'R'||romCands(i)||'#'); end loop;

    -- pOneBuilding: buildings of the rooms (GOOGLE_LOCATION: "52.17,21.05(Budynek A)" - the text in brackets, otherwise
    -- the coordinates to 3 decimal places), rooms of the classes of the group and the lecturer(s) in the period
    if upper(pOneBuilding) = 'Y' then
      for c in (select id, trim(google_location) loc from rooms where trim(google_location) is not null) loop
        bldOf(to_char(c.id)) := case when instr(c.loc, '(') > 0 and instr(c.loc, ')') > instr(c.loc, '(')
                                     then upper(trim(substr(c.loc, instr(c.loc, '(') + 1, instr(c.loc, ')') - instr(c.loc, '(') - 1)))
                                     else substr(c.loc, 1, instr(c.loc, '.') + 3)||','||
                                          substr(c.loc, instr(c.loc, ',') + 1, instr(substr(c.loc, instr(c.loc, ',') + 1), '.') + 3) end;
      end loop;
      for c in (select gc.day, gc.hour, rc.rom_id from gro_cla gc, rom_cla rc
                 where rc.cla_id = gc.cla_id and gc.day between vPer.date_from and vPer.date_to
                   and instr(','||vGroIds||',', ','||gc.gro_id||',') > 0) loop
        nbRom('G'||k(c.day, c.hour)) := case when nbRom.exists('G'||k(c.day, c.hour)) then nbRom('G'||k(c.day, c.hour))||',' end || c.rom_id;
      end loop;
      declare
        ids varchar2(4000) := ','||vLec||',';
      begin
        for i in 1 .. lecN loop ids := ids || lecCands(i) || ','; end loop;
        for c in (select lc.lec_id, lc.day, lc.hour, rc.rom_id from lec_cla lc, rom_cla rc
                   where rc.cla_id = lc.cla_id and lc.day between vPer.date_from and vPer.date_to
                     and instr(ids, ','||lc.lec_id||',') > 0) loop
          nbRom('L'||c.lec_id||'#'||k(c.day, c.hour)) :=
            case when nbRom.exists('L'||c.lec_id||'#'||k(c.day, c.hour)) then nbRom('L'||c.lec_id||'#'||k(c.day, c.hour))||',' end || c.rom_id;
        end loop;
      end;
    end if;

    -- pAdjItem: the classes of the other item (like scheduled_hours_now) and their rooms
    if pAdjItem is not null then
      for c in (select cla.day, cla.hour, (select min(rc.rom_id) from rom_cla rc where rc.cla_id = cla.id) rom_id
                  from spl_items i, classes cla
                 where i.id = pAdjItem
                   and cla.day between vPer.date_from and vPer.date_to
                   and cla.for_id = i.for_id
                   and (   cla.sub_id = i.sub_id
                        or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = i.sub_id))
                   and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = i.gro_id)
                   and (   i.lec_id is null
                        or exists (select 1 from lec_cla lc where lc.cla_id = cla.id and lc.lec_id = i.lec_id))) loop
        adjSet('A'||k(c.day, c.hour)) := nvl(c.rom_id, 0);
      end loop;
      if adjSet.count = 0 then return 'ERR;Wybrana pozycja nie ma jeszcze zajęć w rozkładzie - nie ma do czego dostawić'; end if;
    end if;

    -- items in parallel (pTogether): their groups and lecturers; the hours - the least of the items
    for c in (select i.id, i.gro_id, i.lec_id, greatest(nvl(i.planned_hours, 0) - scheduled_hours_now(i.id), 0) left_h
                from spl_items i
               where instr(','||replace(pTogether, ' ', '')||',', ','||i.id||',') > 0 and i.id <> pItemId
               order by i.id) loop
      exN := exN + 1;
      exItem(exN) := c.id; exGro(exN) := c.gro_id; exLec(exN) := c.lec_id;
      loadBusy('gro_cla', 'gro_id', withExcluded(c.gro_id), 'E'||exN||'#');
      if c.lec_id is not null then loadBusy('lec_cla', 'lec_id', withExcluded(c.lec_id), 'L'||c.lec_id||'#'); end if;
      if c.left_h < vTotal then vTotal := c.left_h; vNote := trim(vNote||' Godziny: najmniej z pozycji planowanych razem.'); end if;
    end loop;
    if exN > 0 and vTotal <= 0 then return 'DONE;0;0'; end if;
    if exN > 0 and romN > 0 and romN < exN + 1 then
      vNote := trim(vNote||' Za mało sal do wyboru dla pozycji planowanych razem ('||(exN + 1)||' sal potrzebnych).');
    end if;

    -- preferred terms (RES_HINTS) of the lecturer(s), the group and the room(s): 'P<resource>#yyyymmdd#<row>' = ratio
    declare
      ids varchar2(4000) := ','||vLec||','||vItem.gro_id||',';
    begin
      for i in 1 .. lecN loop ids := ids || lecCands(i) || ','; end loop;
      for i in 1 .. romN loop
        exit when length(ids) > 3900;
        ids := ids || romCands(i) || ',';
      end loop;
      for c in (select res_id, day, hour, ratio from res_hints
                 where day between vPer.date_from and vPer.date_to and ratio <> 0
                   and instr(ids, ','||res_id||',') > 0) loop
        busy('P'||c.res_id||'#'||k(c.day, c.hour)) := c.ratio;
        vHasPrefs := true;
      end loop;
    end;

    -- one lecturer for all terms: the first one who covers all hours (or most of them)
    if lecN = 0 then
      vCurLec := vLec;
      run;
    else
      vBestLeft := null;
      for i in 1 .. lecN loop
        vCurLec := lecCands(i);
        run;
        if vBestLeft is null or vLeft < vBestLeft - 0.0001 then vBestLeft := vLeft; vBestLec := vCurLec; end if;
        exit when vLeft <= 0;
      end loop;
      if vCurLec <> vBestLec then vCurLec := vBestLec; run; end if;   -- the state of the chosen lecturer (the note)
    end if;
    if vLeft > 0 and not vTooLong then explain; end if;

    return case when vLeft <= 0 then 'OK' else 'PART' end ||';'||fmt(vTotal)||';'||fmt(greatest(vLeft, 0))||';'||
           replace(replace(vNote, '|', ' '), ';', ',')||';'||fmt(round(vScore, 1))|| vRes;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function is_lecture (pForId number) return number is
  v number;
begin
    select count(*) into v from forms
     where id = pForId and (upper(name) like 'WYK%' or upper(abbreviation) in ('W', 'WYK'));
    return case when v > 0 then 1 else 0 end;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function schedule_info (pItemId number) return varchar2 is
  v varchar2(200);
begin
    select is_lecture(i.for_id)||';'||
           nvl(p.show_mon,'+')||nvl(p.show_tue,'+')||nvl(p.show_wed,'+')||nvl(p.show_thu,'+')||
           nvl(p.show_fri,'+')||nvl(p.show_sat,'+')||nvl(p.show_sun,'+')||';'||
           to_char(greatest(nvl(i.planned_hours, 0) - scheduled_hours_now(i.id), 0), 'FM99990.0999', 'NLS_NUMERIC_CHARACTERS=''.,''')||';'||
           to_char(nvl(i.planned_hours, 0), 'FM99990.0999', 'NLS_NUMERIC_CHARACTERS=''.,''')||';'||
           round(item_difficulty(i.id))
      into v
      from spl_items i, periods p
     where i.id = pItemId and p.id = i.per_id;
    return v;
exception
    when no_data_found then return null;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function order_items (pItemIds varchar2, pMode varchar2 default null) return varchar2 is
  v varchar2(4000);
  vHard number := case when upper(pMode) = 'HARD' then 1 else 0 end;
begin
    for c in (select i.id
                from spl_items i, subjects sub, forms xfor, groups gro, lecturers lec
               where instr(','||replace(pItemIds, ' ', '')||',', ','||i.id||',') > 0
                 and sub.id = i.sub_id and xfor.id = i.for_id and gro.id = i.gro_id and lec.id (+) = i.lec_id
               order by case when vHard = 1 then -item_difficulty(i.id) end,
                        i.sort_order, sub.name, xfor.name, gro.abbreviation, lec.last_name, lec.first_name, i.id) loop
      exit when nvl(length(v), 0) > 3980;
      v := v || case when v is not null then ',' end || c.id;
    end loop;
    return v;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function plan_periods (pItemId number) return varchar2 is
  v varchar2(4000);
begin
    for c in (select p.id, p.name
                from spl_items i, periods ip, periods p
               where i.id = pItemId and ip.id = i.per_id
                 and p.sub_period_parent is null
                 and p.date_from <= ip.date_to and p.date_to >= ip.date_from
               order by case when p.id = ip.id then 0 else 1 end, p.name) loop
      exit when nvl(length(v), 0) + length(c.name) > 3900;
      v := v || case when v is not null then '|' end || c.id || ';' || replace(replace(c.name, '|', ' '), ';', ',');
    end loop;
    return v;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function item_difficulty (pItemId number) return number is
  vItem  spl_items%rowtype;
  vPer   periods%rowtype;
  vShow  varchar2(7);
  vSlots number := 0;
  vBusy  number := 0;
  vGro   varchar2(4000);
  vLec   varchar2(4000);
  vNeed  number;
  d      date;
  w      number;
  ok     boolean;
  type tSet is table of number index by varchar2(8);
  offDays tSet;   -- whole days off of the period (classes not allowed), read once
begin
    select * into vItem from spl_items where id = pItemId;
    select * into vPer from periods where id = vItem.per_id;
    vNeed := greatest(nvl(vItem.planned_hours, 0) - scheduled_hours_now(pItemId), 0);
    if vNeed = 0 then return 0; end if;
    vShow := nvl(vPer.show_mon,'+')||nvl(vPer.show_tue,'+')||nvl(vPer.show_wed,'+')||nvl(vPer.show_thu,'+')||
             nvl(vPer.show_fri,'+')||nvl(vPer.show_sat,'+')||nvl(vPer.show_sun,'+');
    for hd in (select day from holiday_days where per_id = vPer.id and hour is null and classes_allowed = '-') loop
      offDays(to_char(hd.day, 'yyyymmdd')) := 1;
    end loop;
    -- terms of the period: days shown, weeks not hidden, not a day off (the whole day)
    d := vPer.date_from;
    while d <= vPer.date_to loop
      ok := substr(vShow, trunc(d) - trunc(d, 'IW') + 1, 1) = '+';
      if ok and vPer.attribs_13 is not null then
        w := (trunc(d, 'IW') - trunc(vPer.date_from, 'IW')) / 7;
        ok := substr(vPer.attribs_13, mod(w, length(vPer.attribs_13)) + 1, 1) <> '-';
      end if;
      if ok then ok := not offDays.exists(to_char(d, 'yyyymmdd')); end if;
      if ok then vSlots := vSlots + nvl(vPer.hours_per_day, 0); end if;
      d := d + 1;
    end loop;
    -- busy terms of the group and the lecturer (with the excluded resources)
    vGro := ','||excluded_ids(vItem.gro_id)||',';
    vLec := ','||excluded_ids(vItem.lec_id)||',';
    select count(*) into vBusy from (
      select day, hour from gro_cla
       where day between vPer.date_from and vPer.date_to and hour <= vPer.hours_per_day and no_conflict_flag is null
         and instr(vGro, ','||gro_id||',') > 0
      union
      select day, hour from lec_cla
       where vItem.lec_id is not null and day between vPer.date_from and vPer.date_to and hour <= vPer.hours_per_day
         and no_conflict_flag is null and instr(vLec, ','||lec_id||',') > 0);
    return round(vNeed * 100 / greatest(vSlots - vBusy, 1), 1);
exception
    when no_data_found then return 0;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function quality_report (pItemIds varchar2) return clob is
  res clob;
  type tNums is table of number index by pls_integer;
  type tSet  is table of number index by varchar2(20);
  dur   tSet;
  occ   tSet;      -- rows of the current day
  vSize number;
  vIds  varchar2(4000);
  vCnt  number;
  vRows number;
  -- summary of the group
  sPlanned number; sSched number; sGaps number; sGapDays number; sLong number; sSingle number; sDays number; sConf number; sCap number;
  dDay  date;
  dHours number; dGaps number;
  dFirst number; dLast number;
  vWeeks number;
  vDetails varchar2(32000);
  procedure w (p varchar2) is begin if p is not null then dbms_lob.writeappend(res, length(p), p); end if; end;
  function f (n number) return varchar2 is begin return to_char(round(n, 2), 'FM99990D99', 'NLS_NUMERIC_CHARACTERS='', '''); end;
  function fx (n number) return varchar2 is begin return rtrim(rtrim(f(n), '0'), ','); end;
  -- the day dDay (rows in occ): hours, gaps, problems
  procedure closeDay (pHpd number) is
    note varchar2(400);
  begin
    if dDay is null then return; end if;
    dHours := 0; dGaps := 0; dFirst := null; dLast := null;
    for x in 1 .. pHpd loop
      if occ.exists(to_char(x)) then
        dHours := dHours + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end;
        if dFirst is null then dFirst := x; end if;
        dLast := x;
      end if;
    end loop;
    if dFirst is not null then
      for x in dFirst .. dLast loop
        if not occ.exists(to_char(x)) then dGaps := dGaps + case when dur.exists(to_char(x)) then dur(to_char(x)) else 1 end; end if;
      end loop;
    end if;
    sDays := sDays + 1;
    sGaps := sGaps + dGaps;
    if dGaps >= 2 then sGapDays := sGapDays + 1; note := note || 'okienka ' || fx(dGaps) || ' godz.; '; end if;
    if dHours > 8 then sLong := sLong + 1; note := note || fx(dHours) || ' godz. zajęć; '; end if;
    if dHours <= 2 then sSingle := sSingle + 1; note := note || 'tylko ' || fx(dHours) || ' godz. w dniu; '; end if;
    if note is not null and nvl(length(vDetails), 0) < 30000 then
      vDetails := vDetails || '<tr><td>' || to_char(dDay, 'yyyy-mm-dd') || '</td><td>' ||
                  to_char(dDay, 'FMDay', 'NLS_DATE_LANGUAGE=POLISH') || '</td><td>' || fx(dHours) || '</td><td>' || fx(dGaps) ||
                  '</td><td>' || hx(rtrim(note, '; ')) || '</td></tr>';
    end if;
    occ.delete;
  end;
begin
    dbms_lob.createtemporary(res, true, dbms_lob.session);
    w('<!DOCTYPE html><html lang="pl"><head><meta charset="utf-8"><title>Plan studiów - raport jakości</title><style>'||
      'body{font-family:"Segoe UI",Arial,sans-serif;color:#1f2937;margin:24px}h1{font-size:22px;margin:0 0 4px}'||
      '.sub{color:#6b7280;margin-bottom:18px}h2{font-size:18px;margin:30px 0 8px;border-bottom:2px solid #e5e7eb;padding-bottom:4px}'||
      'h3{font-size:15px;margin:18px 0 6px}.cards{display:flex;gap:10px;flex-wrap:wrap;margin-bottom:12px}'||
      '.card{border-radius:8px;padding:10px 14px;min-width:130px;background:#f3f4f6}.card b{display:block;font-size:22px}'||
      '.ok{background:#dcfce7}.warn{background:#fef9c3}.err{background:#fee2e2}'||
      'table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d1d5db;padding:4px 8px;text-align:left}'||
      'th{background:#f3f4f6}td.n{text-align:right}tr.left td{background:#fef9c3}tr.over td{background:#fee2e2}'||
      '</style></head><body><h1>Plan studiów - raport jakości</h1><div class="sub">'||to_char(sysdate, 'yyyy-mm-dd hh24:mi')||', '||hx(user)||'</div>');
    for g in (select distinct i.per_id, i.gro_id, gro.abbreviation gro_name, per.name per_name, per.date_from, per.date_to,
                     per.hours_per_day, nvl(gro.number_of_peoples, 0) gsize
                from spl_items i, groups gro, periods per
               where instr(','||replace(pItemIds, ' ', '')||',', ','||i.id||',') > 0
                 and gro.id = i.gro_id and per.id = i.per_id
               order by per.name, gro.abbreviation) loop
      sPlanned := 0; sSched := 0; sGaps := 0; sGapDays := 0; sLong := 0; sSingle := 0; sDays := 0; sConf := 0; sCap := 0;
      vDetails := null; dDay := null; occ.delete; dur.delete;
      vIds := ','||excluded_ids(g.gro_id)||',';
      for r in (select no, nvl(duration, 1) d from grids where no between 1 and g.hours_per_day) loop dur(to_char(r.no)) := r.d; end loop;
      vWeeks := greatest(ceil((g.date_to - g.date_from + 1) / 7), 1);
      w('<h2>' || hx(g.gro_name) || ' &nbsp;<span style="font-weight:normal;color:#6b7280">' || hx(g.per_name) || '</span></h2>');

      -- the plan of the group
      vDetails := null;
      for it in (select sub.name sub_name, xfor.name for_name, lec.last_name||' '||lec.first_name lec_name,
                        nvl(i.planned_hours, 0) pl, scheduled_hours_now(i.id) sch
                   from spl_items i, subjects sub, forms xfor, lecturers lec
                  where i.per_id = g.per_id and i.gro_id = g.gro_id and sub.id = i.sub_id and xfor.id = i.for_id and lec.id (+) = i.lec_id
                  order by i.sort_order, sub.name, xfor.name) loop
        sPlanned := sPlanned + it.pl; sSched := sSched + least(it.sch, it.pl);
        if nvl(length(vDetails), 0) < 30000 then
          vDetails := vDetails || '<tr class="' || case when it.sch > it.pl then 'over' when it.sch < it.pl then 'left' end || '"><td>' ||
                      hx(it.sub_name) || '</td><td>' || hx(it.for_name) || '</td><td>' || hx(trim(it.lec_name)) || '</td><td class="n">' ||
                      fx(it.pl) || '</td><td class="n">' || fx(it.sch) || '</td><td class="n">' || fx(greatest(it.pl - it.sch, 0)) || '</td></tr>';
        end if;
      end loop;
      w('<div class="cards"><div class="card ' || case when sSched >= sPlanned then 'ok' else 'warn' end || '"><b>' || fx(sSched) || ' / ' || fx(sPlanned) ||
        '</b>godz. zaplanowanych / w planie</div>');
      -- placeholder for the cards of the days (written after the analysis below)
      declare
        plan_rows varchar2(32000) := vDetails;
      begin
        -- days of the group: the classes of the group and its excluded groups (e.g. the whole year)
        vDetails := null;
        for c in (select distinct day, hour from gro_cla
                   where day between g.date_from and g.date_to and hour <= g.hours_per_day and no_conflict_flag is null
                     and instr(vIds, ','||gro_id||',') > 0
                   order by day, hour) loop
          if dDay is null or c.day <> dDay then closeDay(g.hours_per_day); dDay := c.day; end if;
          occ(to_char(c.hour)) := 1;
        end loop;
        closeDay(g.hours_per_day);
        -- conflicts: two classes of the group (or of the group and an excluded group) at the same time
        select count(*) into sConf from (
          select distinct a.day, a.hour from gro_cla a, gro_cla b
           where a.gro_id = g.gro_id and a.day between g.date_from and g.date_to and a.no_conflict_flag is null
             and b.day = a.day and b.hour = a.hour and b.cla_id <> a.cla_id and b.no_conflict_flag is null
             and instr(vIds, ','||b.gro_id||',') > 0);
        -- rooms too small
        if g.gsize > 0 then
          select count(*) into sCap from gro_cla gc, rom_cla rc, rooms r
           where gc.gro_id = g.gro_id and gc.day between g.date_from and g.date_to and rc.cla_id = gc.cla_id and r.id = rc.rom_id
             and r.attribn_01 is not null and r.attribn_01 < g.gsize;
        end if;
        w('<div class="card ' || case when sGaps / vWeeks > 2 then 'warn' else 'ok' end || '"><b>' || fx(sGaps) || '</b>godz. okienek (' ||
          fx(sGaps / vWeeks) || ' tygodniowo)</div>');
        w('<div class="card ' || case when sLong > 0 then 'warn' else 'ok' end || '"><b>' || sLong || '</b>dni z ponad 8 godz.</div>');
        w('<div class="card ' || case when sSingle > 0 then 'warn' else 'ok' end || '"><b>' || sSingle || '</b>dni z najwyżej 2 godz.</div>');
        w('<div class="card ' || case when sConf > 0 then 'err' else 'ok' end || '"><b>' || sConf || '</b>terminów z konfliktem grupy</div>');
        w('<div class="card ' || case when sCap > 0 then 'err' else 'ok' end || '"><b>' || sCap || '</b>zajęć w za małej sali' ||
          case when g.gsize = 0 then ' (grupa bez liczby osób)' end || '</div></div>');
        w('<h3>Plan studiów grupy</h3><table><tr><th>Przedmiot</th><th>Forma</th><th>Wykładowca</th><th>Godz. w planie</th>'||
          '<th>Zaplanowano</th><th>Do zaplanowania</th></tr>');
        w(plan_rows);
        w('</table>');
        if vDetails is not null then
          w('<h3>Dni do poprawy (' || sDays || ' dni z zajęciami)</h3><table><tr><th>Data</th><th>Dzień</th><th>Godz. zajęć</th>'||
            '<th>Okienka</th><th>Uwagi</th></tr>');
          w(vDetails);
          w('</table>');
        end if;
        if sCap > 0 then
          w('<h3>Zajęcia w za małej sali (grupa: ' || g.gsize || ' osób)</h3><table><tr><th>Data</th><th>Godzina</th><th>Sala</th>'||
            '<th>Miejsc</th><th>Przedmiot</th></tr>');
          for c in (select gc.day, gc.hour, r.name rname, r.attribn_01 cap, sub.name sub_name
                      from gro_cla gc, rom_cla rc, rooms r, classes cla, subjects sub
                     where gc.gro_id = g.gro_id and gc.day between g.date_from and g.date_to and rc.cla_id = gc.cla_id
                       and r.id = rc.rom_id and r.attribn_01 is not null and r.attribn_01 < g.gsize
                       and cla.id = gc.cla_id and sub.id (+) = cla.sub_id
                     order by gc.day, gc.hour) loop
            w('<tr><td>' || to_char(c.day, 'yyyy-mm-dd') || '</td><td>' || c.hour || '</td><td>' || hx(c.rname) || '</td><td class="n">' ||
              c.cap || '</td><td>' || hx(c.sub_name) || '</td></tr>');
          end loop;
          w('</table>');
        end if;
      end;
    end loop;
    w('</body></html>');
    return res;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function quality_report_prepare (pItemIds varchar2) return number is
begin
    gReport := quality_report(pItemIds);
    return nvl(dbms_lob.getlength(gReport), 0);
end;

function report_chunk (pOffset number) return varchar2 is
begin
    if gReport is null then return null; end if;
    return dbms_lob.substr(gReport, 1000, pOffset);
end;

---------------------------------------------------------------------------------------------------------------------------------------
function adjacent_items (pItemId number) return varchar2 is
  v varchar2(4000);
  vIds varchar2(4000);
  vGro number;
begin
    select gro_id into vGro from spl_items where id = pItemId;
    vIds := ','||excluded_ids(vGro)||',';
    for c in (select i2.id, sub.name||', '||xfor.name||' - '||gro.abbreviation lbl
                from spl_items i, spl_items i2, subjects sub, forms xfor, groups gro
               where i.id = pItemId and i2.per_id = i.per_id and i2.id <> i.id
                 and (instr(vIds, ','||i2.gro_id||',') > 0 or i2.sub_id = i.sub_id)
                 and sub.id = i2.sub_id and xfor.id = i2.for_id and gro.id = i2.gro_id
                 and scheduled_hours_now(i2.id) > 0
               order by case when i2.gro_id = i.gro_id then 0 else 1 end, i2.sort_order, sub.name, xfor.name, gro.abbreviation) loop
      exit when nvl(length(v), 0) + length(c.lbl) > 3900;
      v := v || case when v is not null then '|' end || c.id || ';' || replace(replace(c.lbl, '|', ' '), ';', ',');
    end loop;
    return v;
exception
    when no_data_found then return null;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function gap_suggestions (pPerId number, pGroIds varchar2 default null) return clob is
  res   clob;
  type tSet  is table of number index by varchar2(40);
  type tStr  is table of varchar2(4000) index by varchar2(200);
  type tNums is table of number index by pls_integer;
  type tRows is table of number index by pls_integer;
  vPer  periods%rowtype;
  busy  tSet;           -- 'G|L|R<id>#yyyymmdd#row'
  lbl   tStr;           -- row -> the time of the row (GRIDS.HOUR_FROM or the caption)
  gIds  tNums;          -- the group and its excluded groups
  gN    pls_integer;
  -- block of classes
  bDay  date; bSub number; bFor number; bLec varchar2(4000); bRom varchar2(4000); bRows tRows; bIds tRows; bN pls_integer := 0;
  gCur  number;         -- the group checked
  exCache tStr;         -- group -> the group and its excluded groups (excluded_ids)
  extCache tSet;        -- 'class id#row' -> 1 the rules of the school allow the class at the row / 0 not
  vSeq  number := 0;    -- the suggestions (moves) made
  bSubName varchar2(400); bForName varchar2(400); bLecNames varchar2(4000); bRomNames varchar2(4000);
  -- suggestions of the group (keys: day of the week, rows, move, subject, form, lecturers, rooms - long)
  type tSetL is table of number index by varchar2(4000);
  type tStrL is table of varchar2(4000) index by varchar2(4000);
  sgCnt tSetL; sgRed tSetL; sgLec tSetL; sgTxt tStrL; sgDates tStrL; sgLay tStrL;
  -- the best suggestion of the current day (blocks of the day are checked one by one, each separately - two of them
  -- could close the same gap: only the best one of the day is shown, the next ones after the report is made again)
  dKey varchar2(4000); dTxt varchar2(4000); dRed number; dLec number; dMov number; dDel number; dDay date;
  dLay varchar2(4000);  -- the cells of the group on the day: before -> after
  -- the move of the best suggestion of the day: the classes dIds of the rows dF1 .. to the rows dT1 .., lecturers, rooms
  dIds tRows; dCnt number; dF1 number; dT1 number; dLecV varchar2(4000); dRomV varchar2(4000);
  -- the move checked: the classes of rows mF1 .. mF2 (the first or the last ones of the block) to rows mT1 .. mT2
  -- (mF1 = 0 - nothing moved)
  mF1 number := 0; mF2 number := -1; mT1 number := 0; mT2 number := -1;
  totSug number := 0; totRed number := 0; totLec number := 0; grpCnt number := 0; vGroups number := 0;
  vDetails clob;
  vEx   varchar2(4000);
  vGroNames varchar2(4000);   -- the groups checked (the first 10) - the header of the report

  procedure w (p varchar2) is begin if p is not null then dbms_lob.writeappend(res, length(p), p); end if; end;
  function f (n number) return varchar2 is
  begin return rtrim(rtrim(to_char(round(n, 2), 'FM99990D99', 'NLS_NUMERIC_CHARACTERS='', '''), '0'), ','); end;
  function dk (d date) return varchar2 is begin return to_char(d, 'yyyymmdd'); end;
  -- occupied row x on day d: the group (with its excluded groups) / one lecturer, with the move
  function occG (d date, x number) return boolean is
  begin
    if x between mT1 and mT2 then return true; end if;
    if x between mF1 and mF2 then return false; end if;   -- the moved classes (the group has them alone)
    for i in 1 .. gN loop
      if busy.exists('G'||gIds(i)||'#'||dk(d)||'#'||x) then return true; end if;
    end loop;
    return false;
  end;
  function occL (d date, x number, lec varchar2) return boolean is
  begin
    if x between mT1 and mT2 then return true; end if;
    if x between mF1 and mF2 then return false; end if;
    return busy.exists('L'||lec||'#'||dk(d)||'#'||x);
  end;
  -- gaps (empty cells) of the group / a lecturer (lec not null) on day d with the move
  function gaps (d date, lec varchar2) return number is
    fr number; ls number; s number := 0; o boolean;
  begin
    for x in 1 .. vPer.hours_per_day loop
      if lec is null then o := occG(d, x); else o := occL(d, x, lec); end if;
      if o then if fr is null then fr := x; end if; ls := x; end if;
    end loop;
    if fr is null then return 0; end if;
    for x in fr .. ls loop
      if lec is null then o := occG(d, x); else o := occL(d, x, lec); end if;
      if not o then s := s + 1; end if;   -- cells of the grid (not hours, not times)
    end loop;
    return s;
  end;
  function nth (v varchar2, i number) return varchar2 is
  begin return regexp_substr(replace(v, ';', ','), '[^,]+', 1, i); end;
  procedure setMove (f1 number, f2 number, t1 number, t2 number) is
  begin mF1 := f1; mF2 := f2; mT1 := t1; mT2 := t2; end;

  -- the move (gR gaps less of the group, lR of the lecturers, mov + 1 classes moved, del rows far) better than the best
  -- one (bG null - none yet): the most gaps less of the group and the lecturers together, then the fewest classes
  -- moved, then the shortest move, then the most gaps less of the group
  function better (gR number, lR number, mov number, del number, bG number, bL number, bMov number, bDel number) return boolean is
  begin
    if bG is null then return true; end if;
    if gR + lR > bG + bL + 0.0001 then return true; end if;
    if gR + lR < bG + bL - 0.0001 then return false; end if;
    if mov <> bMov then return mov < bMov; end if;
    if del <> bDel then return del < bDel; end if;
    return gR > bG + 0.0001;
  end;
  -- the occupied cells of the group on day d (with the current move), e.g. '1-2, 5-6'
  function layout (d date) return varchar2 is
    v varchar2(400); fr number;
  begin
    for x in 1 .. vPer.hours_per_day + 1 loop
      if x <= vPer.hours_per_day and occG(d, x) then
        if fr is null then fr := x; end if;
      elsif fr is not null then
        v := v || case when v is not null then ', ' end || fr || case when x - 1 > fr then '-' || (x - 1) end;
        fr := null;
      end if;
    end loop;
    return v;
  end;

  -- gaps of the related group r (a group excluded with the group checked: its classes - the classes of r too) on day d
  -- with the current move: the cells of r and of its excluded groups (the moved classes - of the group gCur)
  function gapsRel (d date, r number) return number is
    ids varchar2(4000); fr number; ls number; s number := 0; o boolean; id varchar2(40);
    function occR (x number) return boolean is
    begin
      for i in 1 .. 200 loop
        id := nth(ids, i);
        exit when id is null;
        if to_number(id) = gCur then
          if x between mT1 and mT2 then return true; end if;
          if not x between mF1 and mF2 and busy.exists('G'||id||'#'||dk(d)||'#'||x) then return true; end if;
        elsif busy.exists('G'||id||'#'||dk(d)||'#'||x) then return true;
        end if;
      end loop;
      return false;
    end;
  begin
    if not exCache.exists(to_char(r)) then exCache(to_char(r)) := excluded_ids(r); end if;
    ids := exCache(to_char(r));
    for x in 1 .. vPer.hours_per_day loop
      o := occR(x);
      if o then if fr is null then fr := x; end if; ls := x; end if;
    end loop;
    if fr is null then return 0; end if;
    for x in fr .. ls loop
      if not occR(x) then s := s + 1; end if;
    end loop;
    return s;
  end;

  -- the rules of the school (planner_utils_ext.before_insert_classes - different in each school): the class cid moved to
  -- row x of day d - allowed (false, an error or another day - not). The same call as planner_utils.insert_classes
  -- (moving a class = deleting + inserting it)
  function extAllows (cid number, d date, x number) return boolean is
    key varchar2(40) := cid||'#'||x;
    c   classes%rowtype;
    vd  date;
    r   boolean;
  begin
    if not extCache.exists(key) then
      begin
        select * into c from classes where id = cid;
        vd := d;
        r := planner_utils_ext.before_insert_classes(vd, x, c.fill, c.sub_id, c.for_id, c.owner, c.calc_lec_ids,
               c.calc_gro_ids, c.calc_rom_ids, c.colour, c.desc1, c.desc2, c.desc3, c.desc4, null, c.calc_lecturers,
               c.calc_groups, c.calc_rooms, c.created_by, 'N');
        extCache(key) := case when r and vd = d then 1 else 0 end;
      exception
        when others then extCache(key) := 0;
      end;
    end if;
    return extCache(key) = 1;
  end;

  -- the best move of the current block: k classes from the beginning or the end of the block (all classes of the block
  -- are the same - the subject, the form, the lecturers, the rooms) to k free cells anywhere in the day. The gaps of the
  -- group less, the lecturers not worse, the group, the lecturers, the rooms free; the best one - function better
  procedure checkBlock is
    red number; lRed number; g0 number; ok boolean; f1 number; f2 number; t2 number; a number;
    bG number; bL number; bF1 number; bF2 number; bT1 number; bT2 number; bLay varchar2(400); lay0 varchar2(400);
    lb tNums;   -- gaps of the lecturers without the move
    rb tNums;   -- gaps of the related groups (gIds without gCur) without the move
    function rng (a number, b number) return varchar2 is
      t varchar2(4000);
    begin
      for x in a .. b loop t := t || case when x > a then ', ' end || lbl(to_char(x)); end loop;
      return case when b > a then 'kratki ' || a || '-' || b else 'kratka ' || a end || ' (' || hx(t) || ')';
    end;
    -- cell x free for the moved classes (cells f1 .. f2 leave)
    function free (x number) return boolean is
    begin
      if x between f1 and f2 then return true; end if;
      for j in 1 .. gN loop
        if busy.exists('G'||gIds(j)||'#'||dk(bDay)||'#'||x) then return false; end if;
      end loop;
      for j in 1 .. 20 loop
        exit when nth(bLec, j) is null;
        if busy.exists('L'||nth(bLec, j)||'#'||dk(bDay)||'#'||x) then return false; end if;
      end loop;
      for j in 1 .. 20 loop
        exit when nth(bRom, j) is null;
        if busy.exists('R'||nth(bRom, j)||'#'||dk(bDay)||'#'||x) then return false; end if;
      end loop;
      return true;
    end;
  begin
    if bN = 0 then return; end if;
    setMove(0, -1, 0, -1);
    g0 := gaps(bDay, null);
    if g0 = 0 then return; end if;
    lay0 := layout(bDay);
    for j in 1 .. 20 loop
      exit when nth(bLec, j) is null;
      lb(j) := gaps(bDay, nth(bLec, j));
    end loop;
    for j in 1 .. gN loop
      if gIds(j) <> gCur then rb(j) := gapsRel(bDay, gIds(j)); end if;
    end loop;
    for k in 1 .. bN loop
      for side in 1 .. case when k = bN then 1 else 2 end loop
        if side = 1 then f1 := bRows(1); f2 := bRows(k); else f1 := bRows(bN - k + 1); f2 := bRows(bN); end if;
        for t1 in 1 .. vPer.hours_per_day - k + 1 loop
          t2 := t1 + k - 1;
          if t1 <> f1 then
            ok := true;
            for x in t1 .. t2 loop
              if not free(x) then ok := false; exit; end if;
            end loop;
            if ok then
              setMove(f1, f2, t1, t2);
              red := g0 - gaps(bDay, null);
              if red > 0.0001 then
                -- the lecturers: no more gaps; lRed - their gaps less
                lRed := 0;
                for j in 1 .. 20 loop
                  exit when nth(bLec, j) is null;
                  a := gaps(bDay, nth(bLec, j));
                  if a > lb(j) + 0.0001 then ok := false; exit; end if;
                  lRed := lRed + lb(j) - a;
                end loop;
                -- the related groups (e.g. the whole year of a subgroup): no more gaps
                if ok then
                  for j in 1 .. gN loop
                    if gIds(j) <> gCur and gapsRel(bDay, gIds(j)) > rb(j) + 0.0001 then ok := false; exit; end if;
                  end loop;
                end if;
                if ok and better(red, lRed, k - 1, abs(t1 - f1), bG, bL, bF2 - bF1, abs(bT1 - bF1)) then
                  -- the rules of the school: each class at its new row (checked last - an external call)
                  for i in 0 .. k - 1 loop
                    if not extAllows(bIds(f1 - bRows(1) + 1 + i), bDay, t1 + i) then ok := false; exit; end if;
                  end loop;
                end if;
                if ok and better(red, lRed, k - 1, abs(t1 - f1), bG, bL, bF2 - bF1, abs(bT1 - bF1)) then
                  bG := red; bL := lRed; bF1 := f1; bF2 := f2; bT1 := t1; bT2 := t2; bLay := layout(bDay);
                end if;
              end if;
              setMove(0, -1, 0, -1);
            end if;
          end if;
        end loop;
      end loop;
    end loop;
    setMove(0, -1, 0, -1);
    if bF1 is null then return; end if;
    -- the best of the day (the blocks of the day one by one) - function better
    if better(bG, bL, bF2 - bF1, abs(bT1 - bF1), dRed, dLec, dMov, dDel) then
      -- one suggestion per day of the week, rows, move and the classes (the same in many weeks - one row with the dates)
      dKey := to_char(bDay - trunc(bDay, 'IW'))||'#'||bF1||'#'||bF2||'#'||bT1||'#'||bSub||'#'||bFor||'#'||bLec||'#'||bRom;
      dTxt := '<td>' || hx(bSubName) || '</td><td>' || hx(bForName) || '</td><td>' || hx(bLecNames) || '</td><td>' ||
              hx(bRomNames) || '</td><td>' || to_char(bDay, 'FMDay', 'NLS_DATE_LANGUAGE=POLISH') || '</td><td class="n">' ||
              (bF2 - bF1 + 1) || '</td><td>' || rng(bF1, bF2) || '</td><td><b>' || rng(bT1, bT2) || '</b></td>';
      dRed := bG; dLec := bL; dMov := bF2 - bF1; dDel := abs(bT1 - bF1); dDay := bDay;
      dLay := to_char(bDay, 'dd.mm') || ': ' || lay0 || ' &rarr; <b>' || bLay || '</b>';
      dCnt := bF2 - bF1 + 1; dF1 := bF1; dT1 := bT1; dLecV := bLec; dRomV := bRom;
      for i in 1 .. dCnt loop dIds(i) := bIds(bF1 - bRows(1) + i); end loop;
    end if;
  end;

  -- the best suggestion of the day -> the suggestions of the group
  procedure flushDay is
    procedure mark (x number, pOn boolean) is
      procedure one (key varchar2) is
      begin if pOn then busy(key) := 1; elsif busy.exists(key) then busy.delete(key); end if; end;
    begin
      one('G'||gCur||'#'||dk(dDay)||'#'||x);
      for j in 1 .. 20 loop exit when nth(dLecV, j) is null; one('L'||nth(dLecV, j)||'#'||dk(dDay)||'#'||x); end loop;
      for j in 1 .. 20 loop exit when nth(dRomV, j) is null; one('R'||nth(dRomV, j)||'#'||dk(dDay)||'#'||x); end loop;
    end;
  begin
    if dKey is null then return; end if;
    vSeq := vSeq + 1;
    for i in 1 .. dCnt loop
      gMvN := gMvN + 1;
      gMvSeq(gMvN) := vSeq; gMvCla(gMvN) := dIds(i); gMvDay(gMvN) := dDay; gMvOld(gMvN) := dF1 + i - 1; gMvNew(gMvN) := dT1 + i - 1;
    end loop;
    for i in 1 .. dCnt loop mark(dF1 + i - 1, false); end loop;
    for i in 1 .. dCnt loop mark(dT1 + i - 1, true); end loop;
    if not sgCnt.exists(dKey) then
      sgCnt(dKey) := 0; sgRed(dKey) := 0; sgLec(dKey) := 0; sgDates(dKey) := null; sgTxt(dKey) := dTxt; sgLay(dKey) := dLay;
    end if;
    sgCnt(dKey) := sgCnt(dKey) + 1;
    sgRed(dKey) := sgRed(dKey) + dRed;
    sgLec(dKey) := sgLec(dKey) + dLec;
    if sgCnt(dKey) <= 8 then sgDates(dKey) := sgDates(dKey) || case when sgDates(dKey) is not null then ', ' end || to_char(dDay, 'dd.mm');
    elsif sgCnt(dKey) = 9 then sgDates(dKey) := sgDates(dKey) || ', ...'; end if;
    dKey := null; dRed := null; dLec := null;
  end;

  -- the suggestions of the group, the most gaps less first
  procedure writeGroup (pName varchar2) is
    k varchar2(4000); bk varchar2(4000); n number := 0; tRed number := 0; tLec number := 0;
  begin
    if sgCnt.count = 0 then return; end if;
    grpCnt := grpCnt + 1;
    k := sgCnt.first;
    while k is not null loop n := n + 1; tRed := tRed + sgRed(k); tLec := tLec + sgLec(k); k := sgCnt.next(k); end loop;
    totSug := totSug + n; totRed := totRed + tRed; totLec := totLec + tLec;
    dbms_lob.append(vDetails, to_clob('<h2>Grupa ' || hx(pName) || ' <span class="sub">- ' || n || ' sugestii, pustych kratek mniej: grupie ' || f(tRed) || ', wykładowcom ' || f(tLec) ||
      '</span></h2><table><tr><th>Przedmiot</th><th>Forma</th><th>Wykładowca</th><th>Sala</th><th>Dzień</th><th>Zajęć do przeniesienia</th><th>Przenieś z</th>'||
      '<th>Przenieś na</th><th>Terminów</th><th>Pustych kratek mniej: grupie</th><th>Pustych kratek mniej: wykładowcy</th>'||
      '<th>Zajęte kratki grupy: przed &rarr; po (pierwszy dzień)</th><th>Daty</th></tr>'));
    loop
      bk := null;
      k := sgCnt.first;
      while k is not null loop
        if bk is null or sgRed(k) + sgLec(k) > sgRed(bk) + sgLec(bk) then bk := k; end if;
        k := sgCnt.next(k);
      end loop;
      exit when bk is null;
      dbms_lob.append(vDetails, to_clob('<tr>' || sgTxt(bk) || '<td class="n">' || sgCnt(bk) || '</td><td class="n">' || f(sgRed(bk)) ||
        '</td><td class="n">' || f(sgLec(bk)) || '</td><td>' || sgLay(bk) || '</td><td>' || sgDates(bk) || '</td></tr>'));
      sgCnt.delete(bk);
    end loop;
    dbms_lob.append(vDetails, to_clob('</table>'));
    sgRed.delete; sgLec.delete; sgTxt.delete; sgDates.delete; sgLay.delete;
  end;
begin
    dbms_lob.createtemporary(res, true, dbms_lob.session);
    dbms_lob.createtemporary(vDetails, true, dbms_lob.session);
    select * into vPer from periods where id = pPerId;
    gMvSeq.delete; gMvCla.delete; gMvDay.delete; gMvOld.delete; gMvNew.delete; gMvN := 0;
    for r in (select no, caption, trim(hour_from) hf from grids where no between 1 and vPer.hours_per_day) loop
      lbl(to_char(r.no)) := nvl(trim(r.hf), trim(r.caption));
    end loop;
    -- all classes of the period: groups, lecturers, rooms
    for c in (select gro_id, day, hour from gro_cla where day between vPer.date_from and vPer.date_to and no_conflict_flag is null) loop
      busy('G'||c.gro_id||'#'||dk(c.day)||'#'||c.hour) := 1;
    end loop;
    for c in (select lec_id, day, hour from lec_cla where day between vPer.date_from and vPer.date_to and no_conflict_flag is null) loop
      busy('L'||c.lec_id||'#'||dk(c.day)||'#'||c.hour) := 1;
    end loop;
    for c in (select rom_id, day, hour from rom_cla where day between vPer.date_from and vPer.date_to and no_conflict_flag is null) loop
      busy('R'||c.rom_id||'#'||dk(c.day)||'#'||c.hour) := 1;
    end loop;

    for g in (select id, abbreviation from (
                select gro.id, gro.abbreviation from groups gro
                 where gro.id > 0
                   and (pGroIds is null or instr(','||replace(pGroIds, ' ', '')||',', ','||gro.id||',') > 0)
                   and exists (select 1 from gro_cla gc where gc.gro_id = gro.id and gc.day between vPer.date_from and vPer.date_to)
                 order by gro.abbreviation)
               where rownum <= 300) loop
      vGroups := vGroups + 1;
      if vGroups <= 10 then vGroNames := vGroNames || case when vGroups > 1 then ', ' end || g.abbreviation; end if;
      gCur := g.id;
      gN := 0; gIds.delete;
      vEx := excluded_ids(g.id);
      for i in 1 .. 200 loop
        exit when nth(vEx, i) is null;
        gN := gN + 1; gIds(gN) := to_number(nth(vEx, i));
      end loop;
      sgCnt.delete;
      bN := 0; dKey := null; dRed := null; dLec := null;
      -- blocks: classes of only this group, the same day, subject, form, lecturers, rooms in the next rows
      for c in (select cla.id, cla.day, cla.hour, cla.sub_id, cla.for_id, nvl(cla.calc_lec_ids, '-') lec, nvl(cla.calc_rom_ids, '-') rom,
                       cla.calc_lecturers, cla.calc_rooms, sub.name sub_name, xfor.name for_name
                  from classes cla, subjects sub, forms xfor
                 where cla.day between vPer.date_from and vPer.date_to and cla.hour <= vPer.hours_per_day
                   and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = g.id)
                   and not exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id <> g.id)
                   and sub.id (+) = cla.sub_id and xfor.id = cla.for_id
                 order by cla.day, cla.sub_id, cla.for_id, nvl(cla.calc_lec_ids, '-'), nvl(cla.calc_rom_ids, '-'), cla.hour) loop
        if bN > 0 and c.day = bDay and c.sub_id = bSub and c.for_id = bFor and c.lec = nvl(bLec, '-') and c.rom = nvl(bRom, '-')
           and c.hour = bRows(bN) + 1 then
          bN := bN + 1; bRows(bN) := c.hour; bIds(bN) := c.id;
        else
          checkBlock;
          if c.day <> bDay then flushDay; end if;
          bN := 1; bRows(1) := c.hour; bIds(1) := c.id; bDay := c.day; bSub := c.sub_id; bFor := c.for_id;
          bLec := case when c.lec <> '-' then c.lec end; bRom := case when c.rom <> '-' then c.rom end;
          bSubName := c.sub_name; bForName := c.for_name; bLecNames := c.calc_lecturers; bRomNames := c.calc_rooms;
        end if;
      end loop;
      checkBlock;
      flushDay;
      writeGroup(g.abbreviation);
    end loop;

    w('<!DOCTYPE html><html lang="pl"><head><meta charset="utf-8"><title>Sugestie: mniej okienek grup</title><style>'||
      'body{font-family:"Segoe UI",Arial,sans-serif;color:#1f2937;margin:24px}h1{font-size:22px;margin:0 0 4px}'||
      '.sub{color:#6b7280;font-weight:normal;font-size:14px}h2{font-size:17px;margin:26px 0 8px;border-bottom:2px solid #e5e7eb;padding-bottom:4px}'||
      '.cards{display:flex;gap:10px;flex-wrap:wrap;margin:14px 0}.card{border-radius:8px;padding:10px 14px;min-width:150px;background:#f3f4f6}'||
      '.card b{display:block;font-size:22px}.ok{background:#dcfce7}.info{background:#e0f2fe;padding:10px 14px;border-radius:8px;font-size:13px}'||
      'table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d1d5db;padding:4px 8px;text-align:left}'||
      'th{background:#f3f4f6}td.n{text-align:right}</style></head><body><h1>Sugestie: mniej okienek grup</h1><div class="sub">'||
      hx(vPer.name)||', '||case when vGroups = 0 then 'brak grup z zajęciami w okresie'
                               when vGroups = 1 then 'grupa <b>'||hx(vGroNames)||'</b>'
                               else 'grupy: <b>'||hx(vGroNames)||'</b>'||case when vGroups > 10 then ' i '||(vGroups - 10)||' innych' end end||
      ', '||to_char(sysdate, 'yyyy-mm-dd hh24:mi')||', '||hx(user)||'</div>');
    w('<div class="cards"><div class="card"><b>'||vGroups||'</b>sprawdzonych grup</div><div class="card ok"><b>'||totSug||
      '</b>sugestii w '||grpCnt||' grupach</div><div class="card ok"><b>'||f(totRed)||'</b>pustych kratek mniej grupom</div><div class="card ok"><b>'||f(totLec)||'</b>pustych kratek mniej wykładowcom</div></div>');
    w('<div class="info"><b>Jak czytać raport.</b> Kratka - jeden wiersz siatki. Okienko - puste kratki między zajęciami w '||
      'tym samym dniu; liczone są puste kratki (np. zajęcia w kratkach 1-2 i 6-7: okienko 3-5 = 3 puste kratki). Sugestia: przenieść zajęcia (tylko tej grupy) z kratek "Przenieś z" na kratki "Przenieś na" tego samego '||
      'dnia - każde zajęcia na odpowiednią kratkę, w tej samej kolejności (np. kratki 1-2 na kratki 4-5: zajęcia z kratki 1 na 4, z kratki 2 na 5). W kratkach docelowych grupa, wykładowcy i sala są wolni, reguły uczelni pozwalają na ten termin; grupie ubywa okienek, a wykładowcom ich nie przybywa.<br>'||
      '<b>Która sugestia.</b> Dla każdego dnia jedna: ta, która usuwa najwięcej okienek grupie i wykładowcom razem; przy równym '||
      'wyniku - mniej przenoszonych zajęć, potem krótsze przesunięcie, potem więcej okienek mniej grupie.<br>'||
      '<b>Kolumny.</b> "Zajęte kratki grupy" - numery kratek z zajęciami grupy w pierwszym z dni przed zmianą i po niej. '||
      'Ten sam ruch w kilku tygodniach jest w jednym wierszu (kolumna Daty), okienek mniej - suma ze wszystkich dni. '||
      'Sugestie są wyznaczone po kolei - każda na rozkładzie po wprowadzeniu poprzednich, więc można wprowadzić je wszystkie '||
      '(przycisk "Zmień rozkład zgodnie z sugestiami"). Po wprowadzeniu zmian utwórz raport ponownie - mogą pojawić się kolejne sugestie.</div>');
    dbms_lob.append(res, vDetails);
    if totSug = 0 then w('<p>Brak sugestii - nie znaleziono przeniesień, które zmniejszają okienka bez pogorszenia planu wykładowców.</p>'); end if;
    w('</body></html>');
    return res;
end;

function gap_suggestions_prepare (pPerId number, pGroIds varchar2 default null) return number is
begin
    gReport := gap_suggestions(pPerId, pGroIds);
    return nvl(dbms_lob.getlength(gReport), 0);
end;

function gap_moves_prepare return number is
  v varchar2(200);
begin
  dbms_lob.createtemporary(gReport, true, dbms_lob.session);
  for i in 1 .. gMvN loop
    v := gMvSeq(i)||';'||gMvCla(i)||';'||to_char(gMvDay(i), 'yyyymmdd')||';'||gMvOld(i)||';'||gMvNew(i)||'|';
    dbms_lob.writeappend(gReport, length(v), v);
  end loop;
  return nvl(dbms_lob.getlength(gReport), 0);
end;

function gap_moves_owners return varchar2 is
  type tSeen is table of number index by varchar2(4000);
  seen tSeen;
  v varchar2(4000);
  o varchar2(4000);
begin
  for i in 1 .. gMvN loop
    begin
      select nvl(owner, '-') into o from classes where id = gMvCla(i);
    exception
      when no_data_found then o := '-';
    end;
    if not seen.exists(o) then
      seen(o) := 1;
      if nvl(length(v), 0) + length(o) + 1 > 3900 then exit; end if;
      v := v || case when v is not null then '|' end || o;
    end if;
  end loop;
  return v;
end;

function gap_moves_noperm (pPlaId number) return number is
  n number := 0;
  c number;
begin
  for i in 1 .. gMvN loop
    select (select count(*) from lec_cla x where x.cla_id = gMvCla(i)
               and not exists (select 1 from lec_pla p where p.pla_id = pPlaId and p.lec_id = x.lec_id))
         + (select count(*) from gro_cla x where x.cla_id = gMvCla(i)
               and not exists (select 1 from gro_pla p where p.pla_id = pPlaId and p.gro_id = x.gro_id))
         + (select count(*) from rom_cla x where x.cla_id = gMvCla(i)
               and not exists (select 1 from rom_pla p where p.pla_id = pPlaId and p.rom_id = x.rom_id))
      into c from dual;
    if c > 0 then n := n + 1; end if;
  end loop;
  return n;
end;

---------------------------------------------------------------------------------------------------------------------------------------
-- topics of classes
function topics_summary (pSubId number) return varchar2 is
  v varchar2(4000);
begin
    select listagg(nvl(xfor.name, 'wszystkie formy')||': '||t.cnt, ', ')
             within group (order by case when t.for_id is null then 1 else 0 end, xfor.name)
      into v
      from (select for_id, count(*) cnt from sub_topics where sub_id = pSubId group by for_id) t, forms xfor
     where xfor.id (+) = t.for_id;
    return v;
end;

-- gTp := the classes of the subjects pSubIds in the period pPerId of the forms with a list of topics: the number of the
-- meeting (the highest of its groups - mx, the lowest - mn), the topic of that number, whether the owner is in pOwners
procedure topics_load (pPerId number, pSubIds varchar2, pOwners varchar2) is
  vSubs varchar2(4000) := ','||replace(pSubIds, ' ', '')||',';
  vOwn  varchar2(4000) := '|'||pOwners||'|';
  vFrom date;
  vTo   date;
begin
    gTp.delete;
    select date_from, date_to into vFrom, vTo from periods where id = pPerId;
    select c.id, c.day, c.hour, c.sub_id, sub.name, xfor.name, c.calc_groups, m.mx, m.mn, c.desc3,
           (select t.topic from sub_topics t where t.sub_id = c.sub_id and nvl(t.for_id, 0) = c.lst and t.topic_no = m.mx),
           (select count(*) from sub_topics t where t.sub_id = c.sub_id and nvl(t.for_id, 0) = c.lst),
           c.owner,
           case when instr(vOwn, '|'||nvl(c.owner, '-')||'|') > 0 then 1 else 0 end
      bulk collect into gTp
      from (-- the classes with a list of topics: of the form (lst = the form) or of all forms (lst = 0)
            select cla.id, cla.day, cla.hour, cla.sub_id, cla.for_id, cla.calc_groups, cla.desc3, cla.owner,
                   case when exists (select 1 from sub_topics t where t.sub_id = cla.sub_id and t.for_id = cla.for_id)
                        then cla.for_id else 0 end lst
              from classes cla
             where cla.day between vFrom and vTo
               and instr(vSubs, ','||cla.sub_id||',') > 0
               and exists (select 1 from sub_topics t where t.sub_id = cla.sub_id and (t.for_id = cla.for_id or t.for_id is null))) c,
           (-- the meetings: the classes of a group (direct groups; no group: -1), subject and form by date and row; a new
            -- meeting - another day or not the next row
            select id, max(m) mx, min(m) mn
              from (select id, sum(nw) over (partition by sub_id, for_id, gro_id order by day, hour, id rows unbounded preceding) m
                      from (select id, sub_id, for_id, gro_id, day, hour,
                                   case when lag(day)  over (partition by sub_id, for_id, gro_id order by day, hour, id) = day
                                         and lag(hour) over (partition by sub_id, for_id, gro_id order by day, hour, id) >= hour - 1
                                        then 0 else 1 end nw
                              from (select cla.id, cla.sub_id, cla.for_id, nvl(gc.gro_id, -1) gro_id, cla.day, cla.hour
                                      from classes cla, gro_cla gc
                                     where cla.day between vFrom and vTo
                                       and instr(vSubs, ','||cla.sub_id||',') > 0
                                       and gc.cla_id (+) = cla.id and gc.is_child (+) = 'N')))
             group by id) m,
           subjects sub, forms xfor
     where m.id = c.id and sub.id = c.sub_id and xfor.id (+) = c.for_id
     order by sub.name, c.sub_id, xfor.name, c.for_id, c.calc_groups, c.day, c.hour, c.id;
end;

function topics_owners (pPerId number, pSubIds varchar2) return varchar2 is
  v     varchar2(4000);
  vSubs varchar2(4000) := ','||replace(pSubIds, ' ', '')||',';
begin
    -- at most 3900 characters (the owners left out are not passed back - their classes are not changed)
    select listagg(o, '|') within group (order by o)
      into v
      from (select o, sum(length(o) + 1) over (order by o) len
              from (select distinct nvl(cla.owner, '-') o
                      from classes cla, periods per
                     where per.id = pPerId and cla.day between per.date_from and per.date_to
                       and instr(vSubs, ','||cla.sub_id||',') > 0
                       and exists (select 1 from sub_topics t where t.sub_id = cla.sub_id and (t.for_id = cla.for_id or t.for_id is null))))
     where len <= 3900;
    return v;
end;

function topics_prepare (pPerId number, pSubIds varchar2, pOwners varchar2) return number is
  type tStr is table of varchar2(100) index by varchar2(40);
  lbl   tStr;   -- row -> GRIDS.HOUR_FROM
  vPer  periods%rowtype;
  i     pls_integer;
  j     pls_integer;
  h1    number; h2 number;
  nCla  number; nChg number; nSame number; nOwn number; nNo number; nMis number;
  tCla  number := 0; tMeet number := 0; tChg number := 0; tSame number := 0; tOwn number := 0; tNo number := 0; tMis number := 0;
  tSub  number := 0;
  vCur  varchar2(4000);   -- the topic field (DESC3) now (the first class of the meeting)
  vFld  varchar2(400);    -- the name of the field DESC3 (CLASS_DESC3)
  vDiff boolean;          -- the classes of the meeting have different texts now
  vOwners varchar2(4000);
  vNote varchar2(4000);
  vCls  varchar2(20);
  vDet  clob;
  procedure w (p varchar2) is begin if p is not null then dbms_lob.writeappend(gReport, length(p), p); end if; end;
  procedure d (p varchar2) is begin if p is not null then dbms_lob.writeappend(vDet, length(p), p); end if; end;
  function same (a pls_integer, b pls_integer) return boolean is
  begin
    return gTp(a).sub_id = gTp(b).sub_id and nvl(gTp(a).for_name, '#') = nvl(gTp(b).for_name, '#')
       and nvl(gTp(a).groups, '#') = nvl(gTp(b).groups, '#') and gTp(a).day = gTp(b).day and gTp(a).mx = gTp(b).mx;
  end;
begin
    select * into vPer from periods where id = pPerId;
    begin
      select trim(value) into vFld from system_parameters where name = 'CLASS_DESC3';
    exception
      when no_data_found then vFld := null;
    end;
    vFld := nvl(vFld, 'Temat zajęć');
    topics_load(pPerId, pSubIds, pOwners);
    for r in (select no, trim(hour_from) hf from grids) loop lbl(to_char(r.no)) := r.hf; end loop;
    dbms_lob.createtemporary(gReport, true, dbms_lob.session);
    dbms_lob.createtemporary(vDet, true, dbms_lob.call);
    i := gTp.first;
    while i is not null loop
      if i = gTp.first or gTp(i).sub_id <> gTp(gTp.prior(i)).sub_id then
        if i <> gTp.first then d('</table>'); end if;
        tSub := tSub + 1;
        d('<h2>'||hx(gTp(i).sub_name)||'</h2><table><tr><th>Forma</th><th>Grupy</th><th>Data</th><th>Kratki</th>'||
          '<th>Spotkanie</th><th>Temat</th><th>Teraz w polu "'||hx(vFld)||'"</th><th>Uwagi</th></tr>');
      end if;
      -- the classes of one meeting
      j := i; h1 := gTp(i).hour; h2 := gTp(i).hour;
      nCla := 0; nChg := 0; nSame := 0; nOwn := 0; nNo := 0; nMis := 0;
      vCur := gTp(i).cur; vDiff := false; vOwners := null;
      while j is not null loop
        exit when not same(i, j);
        nCla := nCla + 1;
        h1 := least(h1, gTp(j).hour); h2 := greatest(h2, gTp(j).hour);
        if nvl(gTp(j).cur, chr(1)) <> nvl(vCur, chr(1)) then vDiff := true; end if;
        if gTp(j).mx <> gTp(j).mn then nMis := nMis + 1; end if;
        if gTp(j).topic is null then nNo := nNo + 1;
        elsif gTp(j).allowed = 0 then
          nOwn := nOwn + 1;
          if instr(', '||vOwners||', ', ', '||nvl(gTp(j).owner, '-')||', ') = 0 and nvl(length(vOwners), 0) < 300 then
            vOwners := vOwners || case when vOwners is not null then ', ' end || nvl(gTp(j).owner, '-');
          end if;
        elsif nvl(gTp(j).cur, chr(1)) = gTp(j).topic then nSame := nSame + 1;
        else nChg := nChg + 1;
        end if;
        j := gTp.next(j);
      end loop;
      tMeet := tMeet + 1; tCla := tCla + nCla; tChg := tChg + nChg; tSame := tSame + nSame; tOwn := tOwn + nOwn;
      tNo := tNo + nNo; tMis := tMis + nMis;
      vNote := null;
      if nNo > 0 then
        vNote := 'brak tematu nr '||gTp(i).mx||' na liście (lista ma '||gTp(i).cnt||' tematów) - bez zmian';
        vCls := 'no';
      elsif nOwn > 0 then
        vNote := 'zajęcia innego planisty ('||vOwners||') - bez zmian';
        vCls := 'own';
      elsif nChg > 0 then
        vNote := 'zostanie wpisany temat';
        vCls := 'chg';
      else
        vNote := 'bez zmian (już wpisany)';
        vCls := 'same';
      end if;
      if nMis > 0 then
        vNote := vNote || '; zajęcia wspólne: w ich grupach to spotkanie nr '||gTp(i).mn||' - '||gTp(i).mx||
                 ' (grupy miały różną liczbę wcześniejszych spotkań), przyjęto nr '||gTp(i).mx;
        if vCls <> 'no' and vCls <> 'own' then vCls := 'mis'; end if;
      end if;
      d('<tr class="'||vCls||'"><td>'||hx(gTp(i).for_name)||'</td><td>'||hx(gTp(i).groups)||'</td><td>'||
        to_char(gTp(i).day, 'yyyy-mm-dd')||'</td><td>'||
        case when h1 = h2 then 'kratka '||h1 else 'kratki '||h1||'-'||h2 end||
        case when lbl.exists(to_char(h1)) and lbl(to_char(h1)) is not null then ' ('||hx(lbl(to_char(h1)))||')' end||
        '</td><td class="n">'||gTp(i).mx||'</td><td>'||hx(gTp(i).topic)||'</td><td>'||
        case when vDiff then '<i>różne w zajęciach spotkania</i>' else hx(vCur) end||'</td><td>'||hx(vNote)||'</td></tr>');
      i := j;
    end loop;
    if gTp.count > 0 then d('</table>'); end if;

    w('<!DOCTYPE html><html lang="pl"><head><meta charset="utf-8"><title>Uzupełnij tematy zajęć - podgląd</title><style>'||
      'body{font-family:"Segoe UI",Arial,sans-serif;color:#1f2937;margin:24px}h1{font-size:22px;margin:0 0 4px}'||
      '.sub{color:#6b7280;font-weight:normal;font-size:14px}h2{font-size:17px;margin:26px 0 8px;border-bottom:2px solid #e5e7eb;padding-bottom:4px}'||
      '.cards{display:flex;gap:10px;flex-wrap:wrap;margin:14px 0}.card{border-radius:8px;padding:10px 14px;min-width:150px;background:#f3f4f6}'||
      '.card b{display:block;font-size:22px}.ok{background:#dcfce7}.warn{background:#fef3c7}.info{background:#e0f2fe;padding:10px 14px;border-radius:8px;font-size:13px}'||
      'table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d1d5db;padding:4px 8px;text-align:left}'||
      'th{background:#f3f4f6}td.n{text-align:right}tr.chg td{background:#f0fdf4}tr.mis td{background:#fefce8}'||
      'tr.no td,tr.own td{color:#6b7280}</style></head><body><h1>Uzupełnij tematy zajęć - podgląd</h1><div class="sub">'||
      hx(vPer.name)||' ('||to_char(vPer.date_from, 'yyyy-mm-dd')||' - '||to_char(vPer.date_to, 'yyyy-mm-dd')||'), '||
      to_char(sysdate, 'yyyy-mm-dd hh24:mi')||', '||hx(user)||'</div>');
    w('<div class="cards"><div class="card"><b>'||tSub||'</b>przedmiotów</div><div class="card"><b>'||tMeet||'</b>spotkań ('||tCla||
      ' zajęć)</div><div class="card ok"><b>'||tChg||'</b>zajęć: zostanie wpisany temat</div><div class="card"><b>'||tSame||
      '</b>zajęć: temat już wpisany</div><div class="card'||case when tNo > 0 then ' warn' end||'"><b>'||tNo||
      '</b>zajęć bez tematu (za krótka lista)</div><div class="card'||case when tOwn > 0 then ' warn' end||'"><b>'||tOwn||
      '</b>zajęć innych planistów</div><div class="card'||case when tMis > 0 then ' warn' end||'"><b>'||tMis||
      '</b>zajęć wspólnych z różną numeracją grup</div></div>');
    w('<div class="info"><b>Jak to działa.</b> Spotkanie - zajęcia grupy z przedmiotu i formy w kolejnych kratkach jednego dnia '||
      '(np. kratki 1-2). Spotkania grupy są numerowane według dat w okresie; spotkanie nr N dostaje temat nr N z listy tematów '||
      'przedmiotu (dla formy zajęć, a gdy forma nie ma własnej listy - z listy dla wszystkich form). Temat jest wpisywany do pola '||
      '"'||hx(vFld)||'" - poprzednia zawartość tego pola jest zastępowana. Zajęcia wspólne kilku grup (np. wykład) mają jeden '||
      'numer: najwyższy z numerów ich grup.<br><b>Bez zmian zostają:</b> zajęcia, dla których lista nie ma tematu o takim numerze, '||
      'oraz zajęcia innych planistów (tylko właściciel zajęć może je zmieniać).<br>Po zmianach w rozkładzie (przeniesienie, '||
      'usunięcie, dodanie zajęć) uruchom "Uzupełnij tematy" ponownie - numeracja zostanie przeliczona.</div>');
    dbms_lob.append(gReport, vDet);
    if gTp.count = 0 then
      w('<p>Brak zajęć wybranych przedmiotów z listą tematów w tym okresie.</p>');
    end if;
    w('</body></html>');
    return nvl(dbms_lob.getlength(gReport), 0);
end;

procedure topics_apply (pPerId number, pSubIds varchar2, pOwners varchar2) is
  type tNums is table of number index by pls_integer;
  type tTxts is table of sub_topics.topic%type index by pls_integer;
  vIds tNums;
  vTxt tTxts;
  n    pls_integer := 0;
  nSame number := 0; nOwn number := 0; nNo number := 0; nMis number := 0;
  i    pls_integer;
begin
    gTpResult := null;
    topics_load(pPerId, pSubIds, pOwners);
    i := gTp.first;
    while i is not null loop
      if gTp(i).mx <> gTp(i).mn then nMis := nMis + 1; end if;
      if gTp(i).topic is null then nNo := nNo + 1;
      elsif gTp(i).allowed = 0 then nOwn := nOwn + 1;
      elsif nvl(gTp(i).cur, chr(1)) = gTp(i).topic then nSame := nSame + 1;
      else
        n := n + 1; vIds(n) := gTp(i).id; vTxt(n) := gTp(i).topic;
      end if;
      i := gTp.next(i);
    end loop;
    forall k in 1 .. n
      update classes set desc3 = vTxt(k) where id = vIds(k);
    gTp.delete;
    gTpResult := n||';'||nSame||';'||nOwn||';'||nNo||';'||nMis;
end;

function topics_result return varchar2 is
begin
    return gTpResult;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function import_report return clob is
  res  clob;
  rok  number;
  rerr number;
  ncr  number := 0;
  procedure w (p varchar2) is begin if p is not null then dbms_lob.writeappend(res, length(p), p); end if; end;
begin
    dbms_lob.createtemporary(res, true, dbms_lob.session);
    select count(case when message is null then 1 end), count(case when message is not null then 1 end)
      into rok, rerr from tt_interface where created_by = user;
    if gCreated is not null then ncr := length(gCreated) - length(replace(gCreated, '|', '')) + 1; end if;
    w('<!DOCTYPE html><html lang="pl"><head><meta charset="utf-8"><title>Plan studiów - import</title><style>'||
      'body{font-family:"Segoe UI",Arial,sans-serif;color:#1f2937;margin:24px}h1{font-size:22px;margin:0 0 4px}'||
      '.sub{color:#6b7280;margin-bottom:18px}h2{font-size:17px;margin:24px 0 8px}.cards{display:flex;gap:12px;flex-wrap:wrap;margin-bottom:18px}'||
      '.card{border-radius:8px;padding:12px 18px;min-width:150px}.card b{display:block;font-size:26px}'||
      '.ok{background:#dcfce7}.err{background:#fee2e2}.new{background:#e0f2fe}'||
      'table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d1d5db;padding:5px 8px;text-align:left}'||
      'th{background:#f3f4f6}td.msg{color:#b91c1c;font-weight:600}ul{columns:3;font-size:13px}</style></head><body>'||
      '<h1>Plan studiów - import z pliku</h1><div class="sub">'||to_char(sysdate, 'yyyy-mm-dd hh24:mi')||', '||hx(user)||'</div>');
    w('<div class="cards"><div class="card ok"><b>'||rok||'</b>zaimportowanych wierszy</div><div class="card err"><b>'||rerr||
      '</b>wierszy z błędami</div><div class="card new"><b>'||ncr||'</b>utworzonych obiektów</div></div>');
    if gCreated is not null then
      w('<h2>Utworzone obiekty</h2><ul>');
      for i in 1 .. ncr loop
        w('<li>'||hx(regexp_substr(gCreated, '[^|]+', 1, i))||'</li>');
      end loop;
      w('</ul>');
    end if;
    if rerr > 0 then
      w('<h2>Wiersze z błędami (pominięte)</h2><table><tr><th>Błąd</th><th>Semestr</th><th>Grupa</th><th>Przedmiot</th>'||
        '<th>Forma</th><th>Wykładowca</th><th>Liczba zajęć</th><th>Integration Id</th></tr>');
      for r in (select * from tt_interface where created_by = user and message is not null order by message, gro_integration_id, sub_integration_id) loop
        w('<tr><td class="msg">'||hx(r.message)||'</td><td>'||hx(r.per_integration_id)||'</td><td>'||hx(r.gro_integration_id)||'</td><td>'||
          hx(r.sub_integration_id)||'</td><td>'||hx(r.for_integration_id)||'</td><td>'||hx(r.lec_integration_id)||'</td><td>'||
          r.classes_cnt||'</td><td>'||hx(r.integration_id)||'</td></tr>');
      end loop;
      w('</table>');
    end if;
    w('</body></html>');
    return res;
end;

function import_report_prepare return number is
begin
    gReport := import_report;
    return nvl(dbms_lob.getlength(gReport), 0);
end;

---------------------------------------------------------------------------------------------------------------------------------------
function hours_to_schedule (pItemId number) return number is
  vResult number;
begin
    select greatest(nvl(planned_hours,0) - nvl(scheduled_hours,0), 0)
      into vResult
      from spl_items
     where id = pItemId;
    return vResult;
exception
    when no_data_found then return 0;
end;

---------------------------------------------------------------------------------------------------------------------------------------
function scheduled_hours_now (pItemId number) return number is
  vResult number;
begin
    select nvl(sum(round(nvl(cla.fill,100)/100 * nvl(g.duration,1), gDecimalPlaces)), 0)
      into vResult
      from spl_items i
         , periods   per
         , classes   cla
         , grids     g
     where i.id    = pItemId
       and per.id  = i.per_id
       and cla.day between per.date_from and per.date_to
       and cla.hour <= nvl(per.hours_per_day, cla.hour)
       and g.no    = cla.hour
       and cla.for_id = i.for_id
       and (   cla.sub_id = i.sub_id
            or exists (select 1 from str_elems se where se.parent_id = cla.sub_id and se.child_id = i.sub_id))
       and exists (select 1 from gro_cla gc where gc.cla_id = cla.id and gc.gro_id = i.gro_id)
       and (   i.lec_id is null
            or exists (select 1 from lec_cla lc where lc.cla_id = cla.id and lc.lec_id = i.lec_id));
    return vResult;
end;

---------------------------------------------------------------------------------------------------------------------------------------
procedure import_from_interface (pDeleteExisting varchar2 default 'N') is
    vId number;
    -- sets pIdCol of the not matched rows: <id of pTable> where <pExpr> = <pIntCol>; ambiguous values are skipped
    procedure match (pIdCol varchar2, pTable varchar2, pExpr varchar2, pIntCol varchar2, pLike boolean default false) is
    begin
      execute immediate
        'update tt_interface set '||pIdCol||' = (select id from '||pTable||' where '||pExpr||
        case when pLike then ' like ''%''||upper('||pIntCol||')||''%''' else ' = upper('||pIntCol||')' end ||')'||
        ' where created_by = user and '||pIdCol||' is null and '||pIntCol||' is not null';
    exception
      when others then null; -- e.g. ORA-01427: more than one object - other rules are tried
    end;
begin
    -- 2026-11: the texts keep their case (a new lecturer / group ... gets the name from the file), compared in upper case
    update tt_interface
       set lec_integration_id = trim(lec_integration_id)
         , gro_integration_id = trim(gro_integration_id)
         , sub_integration_id = trim(sub_integration_id)
         , for_integration_id = trim(for_integration_id)
         , per_integration_id = trim(per_integration_id)
         , message = null
     where created_by = user;
    gCreated := null;

    -- the same matching rules as tt_interface_pkg.import
    match('lec_id', 'lecturers', 'trim(upper(integration_id))', 'lec_integration_id');
    match('lec_id', 'lecturers', 'to_char(id)', 'lec_integration_id');
    match('lec_id', 'lecturers', 'trim(upper(abbreviation))', 'lec_integration_id');
    match('lec_id', 'lecturers', 'trim(upper(title||'' ''||first_name||'' ''||last_name))', 'lec_integration_id');
    match('lec_id', 'lecturers', 'trim(upper(first_name||'' ''||last_name))', 'lec_integration_id');
    match('lec_id', 'lecturers', 'trim(upper(abbreviation||'' ''||title||'' ''||first_name||'' ''||last_name))', 'lec_integration_id', true);
    -- record-level attempt (one ambiguous row does not block the others)
    for rec in (select rowid rid from tt_interface where created_by = user and lec_id is null and lec_integration_id is not null) loop
      begin update tt_interface set lec_id = (select id from lecturers where trim(upper(title||' '||first_name||' '||last_name)) = upper(lec_integration_id)) where rowid = rec.rid and lec_id is null; exception when others then null; end;
      begin update tt_interface set lec_id = (select id from lecturers where trim(upper(first_name||' '||last_name)) = upper(lec_integration_id)) where rowid = rec.rid and lec_id is null; exception when others then null; end;
      begin update tt_interface set lec_id = (select id from lecturers where trim(upper(abbreviation||' '||title||' '||first_name||' '||last_name)) like '%'||upper(lec_integration_id)||'%') where rowid = rec.rid and lec_id is null; exception when others then null; end;
    end loop;

    match('gro_id', 'groups', 'trim(upper(integration_id))', 'gro_integration_id');
    match('gro_id', 'groups', 'to_char(id)', 'gro_integration_id');
    match('gro_id', 'groups', 'trim(upper(abbreviation))', 'gro_integration_id');
    match('gro_id', 'groups', 'trim(upper(name))', 'gro_integration_id');
    match('gro_id', 'groups', 'trim(upper(abbreviation||'' ''||name))', 'gro_integration_id', true);

    match('sub_id', 'subjects', 'trim(upper(integration_id))', 'sub_integration_id');
    match('sub_id', 'subjects', 'to_char(id)', 'sub_integration_id');
    match('sub_id', 'subjects', 'trim(upper(abbreviation))', 'sub_integration_id');
    match('sub_id', 'subjects', 'trim(upper(name))', 'sub_integration_id');
    match('sub_id', 'subjects', 'trim(upper(abbreviation||'' ''||name))', 'sub_integration_id', true);

    match('for_id', 'forms', 'trim(upper(integration_id))', 'for_integration_id');
    match('for_id', 'forms', 'to_char(id)', 'for_integration_id');
    match('for_id', 'forms', 'trim(upper(abbreviation))', 'for_integration_id');
    match('for_id', 'forms', 'trim(upper(name))', 'for_integration_id');
    match('for_id', 'forms', 'trim(upper(abbreviation||'' ''||name))', 'for_integration_id', true);

    match('per_id', 'periods', 'trim(upper(integration_id))', 'per_integration_id');
    match('per_id', 'periods', 'to_char(id)', 'per_integration_id');
    match('per_id', 'periods', 'trim(upper(name))', 'per_integration_id');

    -- 2026-11: missing lecturers, groups, subjects, forms are created - like the import of the timetable
    -- (cla_interface_pkg: the same rules, the permission of the user, the list of the created objects). Only for rows
    -- with a period and the number of classes (a row with an error does not create objects); a period is not created.
    cla_interface_pkg.createStart;
    for r in (select rowid rid, t.* from tt_interface t
               where created_by = user and per_id is not null and classes_cnt is not null
                 and (   lec_id is null and lec_integration_id is not null
                      or gro_id is null and gro_integration_id is not null
                      or sub_id is null and sub_integration_id is not null
                      or for_id is null and for_integration_id is not null)) loop
      savepoint spl_import_row;
      cla_interface_pkg.rowStart;
      declare
        vL number := r.lec_id; vG number := r.gro_id; vS number := r.sub_id; vF number := r.for_id;
        vMsg varchar2(500);
      begin
        if vG is null then vG := cla_interface_pkg.findOrCreate('G', r.gro_integration_id); end if;
        if vS is null then vS := cla_interface_pkg.findOrCreate('S', r.sub_integration_id); end if;
        if vF is null then vF := cla_interface_pkg.findOrCreate('F', r.for_integration_id); end if;
        if vL is null and r.lec_integration_id is not null then vL := cla_interface_pkg.findOrCreate('L', r.lec_integration_id); end if;
        update tt_interface set lec_id = vL, gro_id = vG, sub_id = vS, for_id = vF where rowid = r.rid;
        cla_interface_pkg.rowEnd('Y');
      exception
        when others then
          rollback to spl_import_row;
          cla_interface_pkg.rowEnd('N');
          vMsg := substr('Błąd: ' || regexp_replace(sqlerrm, '^ORA-[0-9]+: ', ''), 1, 500);
          update tt_interface set message = vMsg where rowid = r.rid;
      end;
    end loop;
    gCreated := cla_interface_pkg.createdObjects;

    -- no period: only this error (the missing lecturers, groups ... are created when the period exists)
    update tt_interface
       set message = substr('Błąd: nie znaleziono semestru "' || per_integration_id || '" (brakujące obiekty - wykładowcy, grupy, przedmioty, formy - '||
                            'są tworzone tylko w wierszach z istniejącym semestrem)', 1, 500)
     where created_by = user and message is null and per_id is null;

    -- the lecturer is optional: an error only when given and not found
    update tt_interface
       set message = substr('Błąd: nie znaleziono: '||rtrim(
                         case when gro_id is null then 'grupa, ' end
                       ||case when sub_id is null then 'przedmiot, ' end
                       ||case when for_id is null then 'forma, ' end
                       ||case when per_id is null then 'semestr, ' end
                       ||case when lec_id is null and lec_integration_id is not null then 'wykładowca, ' end, ', '), 1, 500)
     where created_by = user and message is null
       and (gro_id is null or sub_id is null or for_id is null or per_id is null or (lec_id is null and lec_integration_id is not null));
    update tt_interface set message = 'Błąd: Podaj liczbę zajęć'
     where created_by = user and message is null and classes_cnt is null;

    if pDeleteExisting = 'Y' then
      delete from spl_items i
       where exists (select 1 from tt_interface t
                      where t.created_by = user and t.message is null and t.per_id = i.per_id and t.gro_id = i.gro_id);
    end if;

    -- rows with Integration Id: the item with this Integration Id, otherwise the item with the same period, group,
    -- subject, form and lecturer without Integration Id (it gets the Integration Id), otherwise a new item
    for r in (select rowid rid, t.* from tt_interface t
               where created_by = user and message is null and integration_id is not null and integration_id not like 'DUMMY:%') loop
      vId := null;
      begin
        select id into vId from spl_items where integration_id = r.integration_id;
      exception
        when no_data_found then
          begin
            select id into vId from spl_items
             where per_id = r.per_id and gro_id = r.gro_id and sub_id = r.sub_id and for_id = r.for_id
               and nvl(lec_id,0) = nvl(r.lec_id,0) and integration_id is null;
          exception
            when no_data_found then vId := null;
          end;
      end;
      begin
        if vId is null then
          insert into spl_items (id, per_id, gro_id, sub_id, for_id, lec_id, planned_hours, scheduled_hours, integration_id)
          values (spl_seq.nextval, r.per_id, r.gro_id, r.sub_id, r.for_id, r.lec_id, r.classes_cnt, 0, r.integration_id);
        else
          update spl_items
             set per_id = r.per_id, gro_id = r.gro_id, sub_id = r.sub_id, for_id = r.for_id, lec_id = r.lec_id
               , planned_hours = r.classes_cnt, integration_id = r.integration_id
           where id = vId;
        end if;
      exception
        when dup_val_on_index then
          update tt_interface set message = 'Błąd: taka pozycja planu (okres, grupa, przedmiot, forma, wykładowca) ma już inne Integration Id'
           where rowid = r.rid;
      end;
    end loop;

    -- rows without Integration Id: recognized by period, group, subject, form and lecturer; rows with the same item are summed up
    merge into spl_items m
    using (select per_id, gro_id, sub_id, for_id, lec_id, sum(classes_cnt) hours
             from tt_interface
            where created_by = user and message is null and (integration_id is null or integration_id like 'DUMMY:%')
            group by per_id, gro_id, sub_id, for_id, lec_id) n
       on (m.per_id = n.per_id and m.gro_id = n.gro_id and m.sub_id = n.sub_id and m.for_id = n.for_id and nvl(m.lec_id,0) = nvl(n.lec_id,0))
     when matched then update set planned_hours = n.hours
     when not matched then insert (id, per_id, gro_id, sub_id, for_id, lec_id, planned_hours, scheduled_hours)
                           values (spl_seq.nextval, n.per_id, n.gro_id, n.sub_id, n.for_id, n.lec_id, n.hours, 0);

    -- links and scheduled hours, per period and group of the file
    for rec in (select distinct per_id, gro_id from tt_interface where created_by = user and message is null) loop
      recalc_scope(rec.per_id, null, null, rec.gro_id);
    end loop;
end;

---------------------------------------------------------------------------------------------------------------------------------------
begin
    begin
      select to_number(value) into gDecimalPlaces from system_parameters where name = 'GRID_DECIMAL_PLACES';
    exception
      when others then null; -- default 4, the same as tt_planner
    end;
end SPL_PKG;
/
