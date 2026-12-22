create or replace trigger lec_cla_exclusions_t
-- 2026-12 ("zmiana WYKLUCZENIA") - the database guarantee for the exclusions of lecturers (table EXCLUSIONS),
-- the same as GRO_CLA_EXCLUSIONS_T for groups.
--
-- Excluded lecturers must not have classes at the same time. Delphi and WEB check it before saving, but a check in the
-- program alone is not enough: two planners saving at the same moment, an import or a script could still create
-- a conflict. This trigger checks every written LEC_CLA row in the database itself:
--
--   for a written row (group G, day D, hour H, class C):
--     1. the groups excluded with G (EXCLUSIONS, both directions); none -> nothing more to do (one index lookup)
--     2. an exclusive lock of the term D, H (DBMS_LOCK, no waiting, key 'EXCL:L:<YYYYMMDD>:<hour>', released at
--        commit / rollback), common for all lecturers which have exclusions: a second session writing a class of such
--        a group at the same term before the first one commits gets ORA-20050 "another user is modifying data".
--        (Without the lock neither session would see the uncommitted class of the other one.) The price: two
--        sessions writing at the same moment and term two groups which are NOT excluded from each other (C1, C2)
--        also get ORA-20050 - the user saves again a moment later. One lock per term is much cheaper than a lock
--        per group for big operations (measured: 160 classes in one transaction +0.1 s, about 0.7 ms per class).
--     3. a class of an excluded group at D, H (other than C) - unique scans of the existing index LEC_CLA_U, one
--        per excluded group; found -> ORA-20060, the whole statement (the operation of the program) is rolled back.
--
-- Not checked: deletes (they cannot create a conflict), conflicts which already exist (only the written rows are
-- checked), and the AUTO rows of the old parent/child mechanism (see "after each row").
-- Oracle 11g compatible (compound trigger: 11.1+; no newer syntax).
for insert or update of lec_id, day, hour on lec_cla
compound trigger

  -- (gro_id: the id of the resource - the name kept from GRO_CLA_EXCLUSIONS_T)
  type t_row is record (gro_id lec_cla.lec_id%type, day lec_cla.day%type, hour lec_cla.hour%type, cla_id lec_cla.cla_id%type);
  type t_rows is table of t_row index by pls_integer;
  g_rows t_rows;

  -- the rows are only collected here: a row trigger must not read LEC_CLA (ORA-04091 mutating table)
  after each row is
  begin
    -- NO_CONFLICT_FLAG = '+' marks the AUTO rows (grey cells, SUB_ID -1/-2) of the OLD parent/child mechanism
    -- (insert_dependency_classes): they are not classes of this group, only a note that its parent/child has a class.
    -- They are skipped, so that recalculating the grey cells never fails with ORA-20060; the conflict query below
    -- ignores them too (the expression of LEC_CLA_U is null for them). Exclusions do NOT use this field at all -
    -- for ordinary classes it is always null, so without the old mechanism this condition is always true.
    if :new.no_conflict_flag is null then
      g_rows(g_rows.count + 1).gro_id := :new.lec_id;
      g_rows(g_rows.count).day        := :new.day;
      g_rows(g_rows.count).hour       := :new.hour;
      g_rows(g_rows.count).cla_id     := :new.cla_id;
    end if;
  end after each row;

  after statement is
    type t_ids is table of number;
    v_excluded t_ids;
    v_keys     sys.odcivarchar2list := sys.odcivarchar2list();
    v_conflict_gro number;
    v_status   integer;
    v_g        varchar2(100);
    v_e        varchar2(100);
    v_time     varchar2(100);

    -- (a compound trigger does not allow RETURN, also in local functions - procedures only)
    procedure lock_term(p_day date, p_hour number) is
      v_id integer := dbms_utility.get_hash_value('EXCL:L:' || to_char(p_day, 'YYYYMMDD') || ':' || p_hour, 0, 1073741823);
    begin
      v_status := dbms_lock.request(id => v_id, lockmode => dbms_lock.x_mode, timeout => 0, release_on_commit => true);
      -- 4 = this session already holds the lock (an earlier class of the same transaction) - fine
      if v_status = 1 then
        raise_application_error(-20050, 'Inny użytkownik właśnie modyfikuje dane, spróbuj za chwilę.');
      elsif v_status not in (0, 4) then
        raise_application_error(-20051, 'Błąd wewnętrzny blokady terminu (kod ' || v_status || ').');
      end if;
    end;

    procedure group_name(p_id number, p_name out varchar2) is
    begin
      select substr(trim(last_name || ' ' || first_name), 1, 100) into p_name from lecturers where id = p_id;
    exception when no_data_found then
      p_name := '#' || p_id;
    end;

    -- the term for the message: the date and the time of the hour from GRIDS (the number of the hour when not found)
    procedure term_text(p_day date, p_hour number, p_text out varchar2) is
    begin
      select max(hour_from || nvl2(hour_to, '-' || hour_to, null)) into p_text from grids where no = p_hour;
      p_text := to_char(p_day, 'YYYY-MM-DD') || ', ' || nvl(p_text, 'godzina nr ' || p_hour);
    end;
  begin
    for i in 1 .. g_rows.count loop
      select res_id_excluded bulk collect into v_excluded from exclusions where res_id = g_rows(i).gro_id
       union
      select res_id from exclusions where res_id_excluded = g_rows(i).gro_id;

      if v_excluded.count > 0 then
        lock_term(g_rows(i).day, g_rows(i).hour);
        -- one query for all excluded groups; the expression of the index LEC_CLA_U: unique scans, one read per group
        v_keys.delete;
        v_keys.extend(v_excluded.count);
        for j in 1 .. v_excluded.count loop
          v_keys(j) := to_char(v_excluded(j)) || to_char(g_rows(i).day, 'RR/MM/DD') || to_char(g_rows(i).hour);
        end loop;
        begin
          select /*+ cardinality(k 10) */ x.lec_id into v_conflict_gro from table(v_keys) k, lec_cla x
           where (case when x.no_conflict_flag is null then to_char(x.lec_id) || to_char(x.day, 'RR/MM/DD') || to_char(x.hour) else null end) = k.column_value
             and x.cla_id <> g_rows(i).cla_id
             and rownum = 1;
          group_name(g_rows(i).gro_id, v_g);
          group_name(v_conflict_gro, v_e);
          term_text(g_rows(i).day, g_rows(i).hour, v_time);
          raise_application_error(-20060, 'Wykładowcy ' || v_g || ' i ' || v_e || ' są od siebie zależni'
            || ' - nie mogą mieć zajęć w tym samym czasie (' || v_time || ').');
        exception
          when no_data_found then null;
        end;
      end if;
    end loop;
    -- (the state of a compound trigger is created anew for every triggering statement - nothing to clean up)
  end after statement;

end lec_cla_exclusions_t;
/
