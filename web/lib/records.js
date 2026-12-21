// Funkcje okien słownikowych, które działają na rekordzie lub zestawie rekordów (przyciski formularzy Delphi):
//  - współdzielenie rekordu ("Dostęp", TFSharing w UFSharing.pas),
//  - "Edytuj zestaw" (TFMassUpdateSUB: e-mail o zmianach dla zaznaczonych) i usuwanie zaznaczonych rekordów,
//  - "Pobierz z Excel" (TFMassImport.RunImport: wykładowcy, grupy, zasoby, przedmioty, formy),
//  - "Utwórz tygodnie" okresu (TFMain.createWeeks) i ustawienia tygodni po zapisie okresu (TFBrowsePERIODS.AfterPost),
//  - "Tematy zajęć" przedmiotu (USubTopics.SubTopicsEdit, tabela SUB_TOPICS).
'use strict';
const db = require('./db');

const httpError = (status, message) => Object.assign(new Error(message), { status });
const plaId = s => s.roleId || s.plannerId;
const inList = (prefix, values, binds) => values.map((v, i) => { binds[prefix + i] = v; return ':' + prefix + i; }).join(',');
const idsOf = v => [...new Set((v || []).map(Number).filter(n => Number.isInteger(n) && n > 0))];

async function flags(s) {
  const r = (await db.query(s.pool, `select is_integrated, edit_obj_permissions, edit_sharing from planners where id = :id`, { id: s.plannerId }))[0] || {};
  return { integrated: r.IS_INTEGRATED === '+', editPermissions: r.EDIT_OBJ_PERMISSIONS === '+', editSharing: r.EDIT_SHARING === '+' };
}

// --- współdzielenie rekordu -----------------------------------------------------------------
// planiści na liście (FMain.MapPlanners): autoryzacje bieżącego użytkownika oraz on sam, a z EDIT_SHARING - wszyscy
async function sharingPlanners(s, f) {
  return db.query(s.pool, `
    select id, decode(type, 'USER', '', 'ROLE', 'Autoryzacja: ', 'Zewn. ')||name name
      from planners
     where id in (select rol_id from rol_pla where pla_id = :me) or ${f.editSharing ? '0=0' : 'id = :me2'}
     order by decode(type, 'USER', '', 'ROLE', 'Autoryzacja:', 'Zewn.')||name`, f.editSharing ? { me: s.plannerId } : { me: s.plannerId, me2: s.plannerId });
}

async function sharing(s, e, id) {
  if (!e.pla) throw httpError(400, 'To okno nie ma uprawnień do rekordów.');
  const f = await flags(s);
  const planners = await sharingPlanners(s, f);
  const acc = new Map((await db.query(s.pool, `
    select pla_id, max(nvl(access_type, 'E')) a from ${e.pla} where ${e.plaCol} = :id group by pla_id`, { id })).map(r => [r.PLA_ID, r.A]));
  const mine = acc.get(plaId(s)) || 'E';
  return {
    canEdit: f.editPermissions && mine !== 'R',
    reason: !f.editPermissions ? 'Nie posiadasz uprawnień do uruchomienia funkcji Uprawnienia' : mine === 'R' ? 'Masz dostęp do tego rekordu tylko do odczytu.' : '',
    me: plaId(s), user: s.plannerId,
    roles: (await db.query(s.pool, `select rol_id from rol_pla where pla_id = :me`, { me: s.plannerId })).map(r => r.ROL_ID),
    planners: planners.map(p => ({ id: p.ID, name: p.NAME, access: acc.get(p.ID) || '' })),
  };
}

// body: { access: { plaId: 'E' | 'R' | '' } } - zapis tylko zmienionych pozycji planistów z listy (TFSharing.executeSQL)
async function setSharing(s, e, id, body) {
  const cur = await sharing(s, e, id);
  if (!cur.canEdit) throw httpError(403, cur.reason);
  const visible = new Map(cur.planners.map(p => [p.id, p.access]));
  const changes = Object.entries(body.access || {}).map(([k, v]) => [Number(k), ['E', 'R'].includes(v) ? v : ''])
    .filter(([k, v]) => visible.has(k) && visible.get(k) !== v);
  if (!changes.length) return { changed: 0 };
  await db.transaction(s.pool, async conn => {
    for (const [p, a] of changes) {
      await conn.execute(`delete from ${e.pla} where ${e.plaCol} = :id and pla_id = :p`, { id, p });
      if (a) {
        await conn.execute(`
          insert into ${e.pla} (id, pla_id, ${e.plaCol}, access_type, creation_date, created_by, last_update_date, last_updated_by)
          values (${e.plaSeq}.nextval, :p, :id, :a, sysdate, user, sysdate, user)`, { p, id, a });
      }
    }
  });
  return { changed: changes.length };
}

// --- zestaw rekordów ------------------------------------------------------------------------

// rekordy z prawem edycji dla bieżącego planisty / autoryzacji
async function editableIds(s, e, ids) {
  if (!e.pla) return ids;
  const binds = { pla: plaId(s) };
  const rows = await db.query(s.pool, `
    select ${e.plaCol} id from ${e.pla}
     where pla_id = :pla and nvl(access_type, 'E') = 'E' and ${e.plaCol} in (${inList('i', ids, binds)})`, binds);
  return rows.map(r => r.ID);
}

// "Edytuj zestaw": e-mail o zmianach w rozkładach (DIFF_NOTIFICATIONS) dla zaznaczonych rekordów
async function setNotifications(s, e, body) {
  if (!e.fields.some(f => f.name === 'DIFF_NOTIFICATIONS')) throw httpError(400, 'To okno nie ma ustawienia „Email o zmianach”.');
  const ids = idsOf(body.ids).slice(0, 5000);
  if (!ids.length) throw httpError(400, 'Zaznacz rekordy na liście.');
  const value = body.value === '+' ? '+' : '-';
  let count = 0;
  for (let i = 0; i < ids.length; i += 500) {
    const ok = await editableIds(s, e, ids.slice(i, i + 500));
    if (!ok.length) continue;
    await db.transaction(s.pool, async conn => {
      const binds = { v: value };
      const r = await conn.execute(`update ${e.table} set diff_notifications = :v, last_update_date = sysdate, last_updated_by = user
                                     where id in (${inList('i', ok, binds)})`, binds);
      count += r.rowsAffected || 0;
    });
  }
  return { count, skipped: ids.length - count };
}

// --- import z Excela ("Pobierz z Excel", TFMassImport) -----------------------------------------
// nagłówki szablonów (pierwszy wiersz arkusza) - jak verifyHeader
const IMPORT = {
  L: { header: ['Skrót', 'Tytuł', 'Imię', 'Nazwisko', 'Przedmioty', 'Słowa kluczowe', 'Integration Id', 'Jednostka organizacyjna'], key: [0], intId: 6, org: 7, alias: 'LEC', table: 'lecturers' },
  G: { header: ['Skrót', 'Nazwa', 'Liczba studentów', 'Typ grupy(stacjonarne/niestacjonarne/inne)', 'Dodatkowy opis', 'Słowa kluczowe', 'Integration Id', 'Jednostka organizacyjna'], key: [0], intId: 6, org: 7, alias: 'GRO', table: 'groups' },
  S: { header: ['Sala', 'Budynek', 'Pojemność', 'Wyposażenie', 'Słowa kluczowe', 'Integration Id', 'Jednostka organizacyjna'], key: [0, 1], intId: 5, org: 6, alias: 'ROM', table: 'rooms' },
  SUB: { header: ['Skrót', 'Nazwa', 'Kierunki', 'Słowa kluczowe', 'Integration Id', 'Jednostka organizacyjna'], key: [0], intId: 4, org: 5, alias: 'SUB', table: 'subjects' },
  FOR: { header: ['Skrót', 'Nazwa', 'Rodzaj (C=Forma zajęć R=Forma rezerwacji)', 'Integration Id'], key: [0], intId: 3, org: null, alias: 'FOR', table: 'forms' },
};
const randomColour = () => { const v = () => 128 + Math.floor(Math.random() * 128); return v() | (v() << 8) | (v() << 16); };
const cellStr = v => (v === null || v === undefined ? '' : String(v).trim());

// body: { header: [...], rows: [[...], ...], test: bool } - komórki jako tekst; wiersz tylko z Integration Id = usunięcie
async function importRows(s, type, body) {
  const def = IMPORT[type];
  if (!def) throw httpError(400, 'Import z Excela jest dostępny dla wykładowców, grup, zasobów, przedmiotów i form.');
  const f = await flags(s);
  if (f.integrated) throw httpError(403, 'Ponieważ uruchomiono funkcje Zasilanie danymi innego systemu, ta funkcja nie jest dostępna');
  const header = (body.header || []).map(cellStr);
  const got = header.slice(0, def.header.length).join(', ');
  if (got.toLowerCase() !== def.header.join(', ').toLowerCase()) {
    throw httpError(400, `Ups, czy na pewno użyto odpowiedni szablon pliku? Pierwszy wiersz powinien zawierać nagłówek.\nPOWINNO BYĆ: ${def.header.join(', ')}\nJEST: ${got}`);
  }
  // wiersze do pierwszego pustego (jak repeat ... until not rowHasData)
  const rows = [];
  for (const r of body.rows || []) {
    const c = def.header.map((_, i) => cellStr(r[i]));
    if (c.every(x => x === '')) break;
    rows.push(c);
  }
  if (rows.length > 20000) throw httpError(400, 'Za dużo wierszy (najwyżej 20000).');
  const me = plaId(s);
  const roles = s.roleId && s.roleId !== s.plannerId ? [s.plannerId, s.roleId] : [s.plannerId];
  const recordText = (row, n) => `Rekord danych:\nWiersz: ${n}\n` + def.header.map((h, i) => `${h}: ${row[i]}`).join('\n') + '\n\n';

  let count = 0;
  await db.transaction(s.pool, async conn => {
    const q = async (sql, b) => (await conn.execute(sql, b || {})).rows;
    const orgDefault = (await q('select min(id) id from org_units'))[0].ID;
    for (const [i, c] of rows.entries()) {
      const n = i + 2;
      const rawIntId = c[def.intId];
      const others = c.filter((_, k) => k !== def.intId);
      const isDelete = rawIntId !== '' && others.every(x => x === '');
      const intId = rawIntId || def.key.map(k => c[k]).join(', ');
      try {
        if (isDelete) {
          // usunięcie rekordu o podanym Integration Id - tylko z prawem edycji (deleteIfPermitted)
          const obj = (await q(`select max(id) id from ${def.table} where integration_id = :i`, { i: rawIntId }))[0].ID;
          if (!obj) continue;
          const ok = (await q(`select count(1) n from ${def.alias}_pla where pla_id = :p and ${def.alias}_id = :o and access_type = 'E'`, { p: me, o: obj }))[0].N;
          if (!ok) throw httpError(403, `Brak uprawnienia do usuniecia rekordu (integration_id=${rawIntId}). Wymagane jest uprawnienie ${def.alias}_PLA dla biezacego uzytkownika lub roli.`);
          await conn.execute(`delete from ${def.table} where id = :id`, { id: obj });
          count++;
          continue;
        }
        let org = null;
        if (def.org !== null) {
          const o = c[def.org];
          org = o ? ((await q('select max(id) id from org_units where integration_id = :a or name = :b or code = :c', { a: o, b: o, c: o }))[0].ID) : null;
          org = org || orgDefault;
        }
        const colour = randomColour();
        if (type === 'L') {
          await conn.execute(`
            merge into lecturers m using (select :abbreviation abbreviation, :title title, :first_name first_name, :last_name last_name, :colour colour, :orguni_id orguni_id, :desc1 desc1, :desc2 desc2, :integration_id integration_id from dual) new
               on (m.integration_id = new.integration_id)
             when not matched then insert (id, abbreviation, title, first_name, last_name, colour, orguni_id, desc1, desc2, integration_id, diff_notifications)
                  values (main_seq.nextval, new.abbreviation, new.title, new.first_name, new.last_name, new.colour, new.orguni_id, new.desc1, new.desc2, new.integration_id, '-')
             when matched then update set title = new.title, first_name = new.first_name, last_name = new.last_name, desc1 = new.desc1, desc2 = new.desc2, abbreviation = new.abbreviation, orguni_id = new.orguni_id`,
          { abbreviation: c[0] || null, title: c[1] || null, first_name: c[2] || null, last_name: c[3] || null, colour, orguni_id: org, desc1: c[4] || null, desc2: c[5] || null, integration_id: intId });
        } else if (type === 'G') {
          const t = { stacjonarne: 'STATIONARY', niestacjonarne: 'EXTRAMURAL', inne: 'OTHER', podyplomowe: 'OTHER' }[c[3].toLowerCase()] || c[3];
          if (!['STATIONARY', 'EXTRAMURAL', 'OTHER'].includes(t)) throw httpError(400, `W kolumnie 4 dozwolone wartości to: "stacjonarne" lub "niestacjonarne" lub "inne". Jest: "${c[3]}"`);
          const people = c[2] === '' ? null : Number(c[2].replace(',', '.'));
          if (people !== null && !Number.isFinite(people)) throw httpError(400, `Liczba studentów musi być liczbą. Jest: "${c[2]}"`);
          await conn.execute(`
            merge into groups m using (select :abbreviation abbreviation, :name name, :colour colour, :group_type group_type, :number_of_peoples number_of_peoples, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new
               on (m.integration_id = new.integration_id)
             when not matched then insert (id, abbreviation, name, colour, group_type, number_of_peoples, desc1, desc2, orguni_id, integration_id)
                  values (main_seq.nextval, new.abbreviation, new.name, new.colour, new.group_type, new.number_of_peoples, new.desc1, new.desc2, new.orguni_id, new.integration_id)
             when matched then update set name = new.name, group_type = new.group_type, number_of_peoples = new.number_of_peoples, desc1 = new.desc1, desc2 = new.desc2, abbreviation = new.abbreviation, orguni_id = new.orguni_id`,
          { abbreviation: c[0] || null, name: c[1] || null, colour, group_type: t, number_of_peoples: people, desc1: c[4] || null, desc2: c[5] || null, orguni_id: org, integration_id: intId });
        } else if (type === 'S') {
          const cap = c[2] === '' ? null : Number(c[2].replace(',', '.'));
          if (cap !== null && !Number.isFinite(cap)) throw httpError(400, `Pojemność musi być liczbą. Jest: "${c[2]}"`);
          await conn.execute(`
            merge into rooms m using (select :name name, :colour colour, 1 rescat_id, :attribs_01 attribs_01, :attribn_01 attribn_01, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new
               on (m.name = new.name and m.attribs_01 = new.attribs_01)
             when not matched then insert (id, name, colour, rescat_id, attribs_01, attribn_01, desc1, desc2, orguni_id, integration_id)
                  values (main_seq.nextval, new.name, new.colour, new.rescat_id, new.attribs_01, new.attribn_01, new.desc1, new.desc2, new.orguni_id, new.integration_id)
             when matched then update set attribn_01 = new.attribn_01, desc1 = new.desc1, desc2 = new.desc2, integration_id = new.integration_id, orguni_id = new.orguni_id`,
          { name: c[0] || null, colour, attribs_01: c[1] || null, attribn_01: cap, desc1: c[3] || null, desc2: c[4] || null, orguni_id: org, integration_id: intId });
        } else if (type === 'SUB') {
          await conn.execute(`
            merge into subjects m using (select :abbreviation abbreviation, :name name, :colour colour, :desc1 desc1, :desc2 desc2, :orguni_id orguni_id, :integration_id integration_id from dual) new
               on (m.integration_id = new.integration_id)
             when not matched then insert (id, abbreviation, name, colour, desc1, desc2, orguni_id, integration_id)
                  values (main_seq.nextval, new.abbreviation, new.name, new.colour, new.desc1, new.desc2, new.orguni_id, new.integration_id)
             when matched then update set name = new.name, desc1 = new.desc1, desc2 = new.desc2, abbreviation = new.abbreviation, orguni_id = new.orguni_id`,
          { abbreviation: c[0] || null, name: c[1] || null, colour, desc1: c[2] || null, desc2: c[3] || null, orguni_id: org, integration_id: intId });
        } else if (type === 'FOR') {
          if (!['C', 'R'].includes(c[2])) throw httpError(400, 'W kolumnie 3 dozwolone wartości to: "C" lub "R". C=rodzaj zajęcia. R=rodzaj rezerwacji');
          await conn.execute(`
            merge into forms m using (select :abbreviation abbreviation, :name name, :kind kind, :colour colour, :integration_id integration_id from dual) new
               on (m.integration_id = new.integration_id)
             when not matched then insert (id, abbreviation, name, kind, colour, integration_id)
                  values (main_seq.nextval, new.abbreviation, new.name, new.kind, new.colour, new.integration_id)
             when matched then update set name = new.name, kind = new.kind, abbreviation = new.abbreviation`,
          { abbreviation: c[0] || null, name: c[1] || null, kind: c[2], colour, integration_id: intId });
        }
        // uprawnienie dla importującego i jego autoryzacji (addPermission)
        const where = type === 'S' ? 'name = :a and attribs_01 = :b' : 'integration_id = :a';
        const obj = (await q(`select max(id) id from ${def.table} where ${where}`, type === 'S' ? { a: c[0], b: c[1] || null } : { a: intId }))[0].ID;
        for (const p of roles) {
          await conn.execute(`
            merge into ${def.alias}_pla m using (select :p ppla_id, :o pobj_id from dual) new on (m.pla_id = new.ppla_id and m.${def.alias}_id = new.pobj_id)
             when not matched then insert (id, pla_id, ${def.alias}_id) values (${def.alias}pla_seq.nextval, new.ppla_id, new.pobj_id)`, { p, o: obj });
        }
        count++;
      } catch (err) {
        const msg = err.status ? err.message : err.errorNum === 1 ? `Taki rekord już wprowadzono. Komunikat z bazy danych: ${err.message}` : `Komunikat z bazy danych: ${err.message}`;
        throw httpError(err.status || 400, recordText(c, n) + msg);
      }
    }
    // uruchomienie testowe: wycofanie wszystkiego
    if (body.test) throw Object.assign(new Error('test'), { rollbackOnly: true });
  }).catch(err => { if (!err.rollbackOnly) throw err; });
  return { count: body.test ? rows.length : count, test: !!body.test };
}

// --- tygodnie okresu ------------------------------------------------------------------------
// SQLCreateWeeks (UFMain.dfm): tygodnie okresu od nowa (stare tygodnie i ich dni wolne są kasowane); tydzień dostaje
// ustawienia okresu, nazwę "okres (RRRR-TT: dd-mmm-dd-mmm)", dni wolne swojego zakresu; potem uprawnienia okresu (createWeeks)
const CREATE_WEEKS = `
DECLARE
    v_record periods%ROWTYPE;
    pId number := :pid;
    plaId number := :plaid;
    OriginalName varchar2(500);
    weekNum number := 0;
BEGIN
    SELECT * INTO v_record FROM periods WHERE ID = pId;
    OriginalName :=  v_record.Name;
    delete from holiday_days where per_id in (select id from periods where sub_period_parent = pId);
    delete from periods where sub_period_parent = pId;
    for week in (
        select date_from, date_to,  TO_CHAR(date_from, 'IYYY')||'-'|| LPAD(TO_CHAR(date_from, 'IW'), 2, '0') ||': '|| to_char(date_from,'dd-mon', 'NLS_DATE_LANGUAGE=POLISH')||'-'||to_char(date_to,'dd-mon', 'NLS_DATE_LANGUAGE=POLISH') Name from
        (
        select greatest(first_day_of_week, v_record.date_from) date_from, LEAST (first_day_of_week + 6, v_record.date_to) date_to from
        (
        SELECT TRUNC(v_record.date_from, 'IW') + (LEVEL - 1) * 7 AS first_day_of_week
        FROM dual
        CONNECT BY TRUNC(v_record.date_from, 'IW') + (LEVEL - 1) * 7 <= v_record.date_to
        ORDER BY first_day_of_week
        )
        )
        ORDER BY date_from
    ) loop
      weekNum := weekNum + 1;
      v_record.ID := main_seq.nextval;
      v_record.Name := OriginalName ||' (' || week.name || ')';
      v_record.date_from := week.date_from;
      v_record.date_to   := week.date_to;
      v_record.integration_id := null;
      v_record.attribs_13 := null;
      v_record.parent_per_id := pId;
      v_record.sub_period_parent := pId;
      v_record.sub_period_num := weekNum;
      declare
        c number;
      begin
        select count(1) into c from periods where name = v_record.Name and rownum = 1;
        if c = 0 then
          INSERT INTO periods VALUES v_record;
          INSERT INTO per_pla (id, per_id, pla_id) VALUES (perpla_seq.nextval, v_record.id, plaId);
          INSERT INTO holiday_days (id, day, hour, type, classes_allowed, per_id)
          SELECT RES_SEQ.NEXTVAL, hd.day, hd.hour, hd.type, hd.classes_allowed, v_record.id
            FROM holiday_days hd
           WHERE hd.per_id = pId and hd.day between week.date_from and week.date_to;
        end if;
      end;
    end loop;
    -- uprawnienia tygodni jak okresu
    delete from per_pla where per_id in (select id from periods where sub_period_parent = pId);
    insert into per_pla (id, per_id, pla_id, access_type)
    select perpla_seq.nextval, w.id, p.pla_id, p.access_type
      from per_pla p, periods w
     where p.per_id = pId and w.sub_period_parent = pId;
END;`;

// tygodnie zostają (te same id), dostają ustawienia okresu, jego dni wolne i uprawnienia (TFBrowsePERIODS.AfterPost, 'SAME')
const SYNC_WEEKS = `
declare
  pid  number := :pid;
  cols varchar2(32767);
begin
  for c in (select column_name from user_tab_columns
             where table_name = 'PERIODS'
               and column_name not in ('ID', 'NAME', 'DATE_FROM', 'DATE_TO', 'INTEGRATION_ID', 'ATTRIBS_13',
                                       'PARENT_PER_ID', 'SUB_PERIOD_PARENT', 'SUB_PERIOD_NUM',
                                       'CREATION_DATE', 'CREATED_BY', 'LAST_UPDATE_DATE', 'LAST_UPDATED_BY')
               and data_type not in ('LONG', 'LONG RAW')
             order by column_id) loop
    cols := cols || case when cols is not null then ',' end || c.column_name;
  end loop;
  if cols is null then
    -- tabela w innym schemacie (synonim publiczny): kolumny właściciela tabeli
    for c in (select column_name from all_tab_columns
               where table_name = 'PERIODS' and owner = (select table_owner from all_synonyms where synonym_name = 'PERIODS' and owner = 'PUBLIC' and rownum = 1)
                 and column_name not in ('ID', 'NAME', 'DATE_FROM', 'DATE_TO', 'INTEGRATION_ID', 'ATTRIBS_13',
                                         'PARENT_PER_ID', 'SUB_PERIOD_PARENT', 'SUB_PERIOD_NUM',
                                         'CREATION_DATE', 'CREATED_BY', 'LAST_UPDATE_DATE', 'LAST_UPDATED_BY')
                 and data_type not in ('LONG', 'LONG RAW')
               order by column_id) loop
      cols := cols || case when cols is not null then ',' end || c.column_name;
    end loop;
  end if;
  execute immediate 'update periods w set ('||cols||') = (select '||cols||' from periods p where p.id = :1) where w.sub_period_parent = :2' using pid, pid;
  delete from holiday_days where per_id in (select id from periods where sub_period_parent = pid);
  insert into holiday_days (id, day, hour, type, classes_allowed, per_id)
  select res_seq.nextval, hd.day, hd.hour, hd.type, hd.classes_allowed, w.id
    from holiday_days hd, periods w
   where hd.per_id = pid and w.sub_period_parent = pid and hd.day between w.date_from and w.date_to;
  delete from per_pla where per_id in (select id from periods where sub_period_parent = pid);
  insert into per_pla (id, per_id, pla_id, access_type)
  select perpla_seq.nextval, w.id, p.pla_id, p.access_type
    from per_pla p, periods w
   where p.per_id = pid and w.sub_period_parent = pid;
end;`;

async function createWeeks(conn, s, periodId) {
  await conn.execute(CREATE_WEEKS, { pid: periodId, plaid: plaId(s) });
  return (await conn.execute('select count(*) n from periods where sub_period_parent = :p', { p: periodId })).rows[0].N;
}

// po zapisie okresu z tygodniami: zmiana dat - tygodnie od nowa; inaczej - ustawienia okresu w tygodniach
async function afterPeriodSave(conn, s, periodId) {
  const st = (await conn.execute(`
    select case when count(*) = 0 then 'NONE'
                when min(w.date_from) <> max(p.date_from) or max(w.date_to) <> max(p.date_to) then 'DATES'
                else 'SAME' end st
      from periods w, periods p where p.id = :p and w.sub_period_parent = p.id`, { p: periodId })).rows[0].ST;
  if (st === 'DATES') await createWeeks(conn, s, periodId);
  else if (st === 'SAME') await conn.execute(SYNC_WEEKS, { pid: periodId });
}

// --- tematy zajęć przedmiotu ------------------------------------------------------------------

async function topics(s, subId, forId) {
  const name = (await db.query(s.pool, 'select name from subjects where id = :id', { id: subId }))[0];
  if (!name) throw httpError(404, 'Nie znaleziono przedmiotu.');
  const all = (await db.query(s.pool, 'select count(*) n from sub_topics where sub_id = :s and for_id is null', { s: subId }))[0].N;
  const forms = await db.query(s.pool, `
    select f.id, f.name, (select count(*) from sub_topics t where t.sub_id = :s1 and t.for_id = f.id) n,
           case when exists (select 1 from classes c where c.sub_id = :s2 and c.for_id = f.id) then 1 else 0 end used
      from forms f
     order by case when (select count(*) from sub_topics t where t.sub_id = :s3 and t.for_id = f.id) > 0 then 0
                   when exists (select 1 from classes c where c.sub_id = :s4 and c.for_id = f.id) then 1 else 2 end, f.name`,
  { s1: subId, s2: subId, s3: subId, s4: subId });
  const list = [{ id: '', name: '(wszystkie formy)', count: all }, ...forms.map(f => ({ id: String(f.ID), name: f.NAME, count: f.N }))];
  // lista pokazywana: wskazana, pierwsza z tematami albo "(wszystkie formy)"
  const sel = forId !== null && forId !== undefined && list.some(x => x.id === String(forId)) ? String(forId) : (list.find(x => x.count > 0) || list[0]).id;
  const rows = await db.query(s.pool, `select topic from sub_topics where sub_id = :s and nvl(for_id, 0) = :f order by topic_no`, { s: subId, f: Number(sel) || 0 });
  return { subject: name.NAME, forms: list, form: sel, topics: rows.map(r => r.TOPIC) };
}

// zapis listy przedmiotu i formy: delete + insert (numery 1, 2, ... - linie niepuste); temat najwyżej 200 bajtów
async function saveTopics(s, subId, body) {
  const forId = body.form ? Number(body.form) : null;
  const lines = (body.topics || []).map(x => String(x).trim()).filter(Boolean);
  const tooLong = lines.map((t, i) => (Buffer.byteLength(t, 'utf8') > 200 ? i + 1 : 0)).filter(Boolean);
  if (tooLong.length) throw httpError(400, `Za długie tematy nr: ${tooLong.join(', ')}. Temat może mieć najwyżej 200 bajtów (polska litera zajmuje 2 bajty). Skróć je i zapisz ponownie.`);
  await db.transaction(s.pool, async conn => {
    await conn.execute('delete from sub_topics where sub_id = :s and nvl(for_id, 0) = :f', { s: subId, f: forId || 0 });
    for (const [i, t] of lines.entries()) {
      await conn.execute(`
        insert into sub_topics (id, sub_id, for_id, topic_no, topic, creation_date, created_by, last_update_date, last_updated_by)
        values (spl_seq.nextval, :s, :f, :n, :t, sysdate, user, sysdate, user)`, { s: subId, f: forId, n: i + 1, t });
    }
  });
  return { count: lines.length };
}

module.exports = { sharing, setSharing, setNotifications, editableIds, importRows, IMPORT, createWeeks, afterPeriodSave, topics, saveTopics, idsOf };
