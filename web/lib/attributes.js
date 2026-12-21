// Atrybuty (pola definiowane przez użytkownika, "flex") okien słownikowych - jak mechanizm flex w TFBrowseParent
// (commonMS\UFBrowseParent.pas). Kolumny ATTRIBS_01..15 (tekst), ATTRIBN_01..15 (liczba), ATTRIBD_01..15 (data) są w każdej
// tabeli słownikowej; ich znaczenie opisuje tabela FLEX_COL_USAGE (form_name = nazwa formularza Delphi, np. FBrowseLECTURERS,
// context_name = 'DEFAULT', a dla zasobów - nazwa kategorii zasobu, jak flexSetContextNameInFormView w UFBrowseROOMS).
// Atrybut: etykieta (caption), szerokość, wymagany (required '+'), wartość domyślna (sql_default_value - zapytanie),
// warunek poprawności (sql_check_procedure - zapytanie z :current, wynik 'ERROR' = błąd, komunikat sql_check_message),
// system_flag '+' - atrybut systemowy (np. Budynek, Pojemność sali): nie można go usunąć.
'use strict';
const db = require('./db');

const MAX_FLEX = 15;   // maxFlexs w UFBrowseParent
const TYPES = { S: 'tekst', N: 'liczba', D: 'data' };
const isAttr = c => /^ATTRIB[SND]_\d\d$/.test(c);
const typeOf = c => c[6];

const httpError = (status, message) => Object.assign(new Error(message), { status });

// warunki poprawności do wyboru (popupItems w UFFlexNewAttribute)
const CHECK_PRESETS = [
  { type: 'S', label: 'Wpisz maks. 100 znaków', sql: "select case when Length(nvl(:current,'.')) <= 100 then null else 'ERROR' end from dual" },
  { type: 'S', label: 'Wpisz od 1 do 100 znaków', sql: "select case when Length(nvl(:current,'.')) between 1 and 100 then null else 'ERROR' end from dual" },
  { type: 'S', label: 'Pole może zawierać tylko wielkie litery', sql: "select case when upper(nvl(:current,'.'))=nvl(:current,'.') then null else 'ERROR' end from dual" },
  { type: 'S', label: 'Pole może zawierać tylko małe litery', sql: "select case when lower(nvl(:current,'.'))=nvl(:current,'.') then null else 'ERROR' end from dual" },
  { type: 'N', label: 'Liczba musi zawierać się w zakresie od 1 do 4', sql: "select case when nvl(:current,-1) between 1 and 4 then null else 'ERROR' end from dual" },
  { type: 'N', label: 'Liczba musi być podzielna przez 4', sql: "select case when mod(:current,4) = 0  then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data musi należeć do roku 2010', sql: "select case when :current between date'2010-01-01' and date'2010-12-31' then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data musi być pierwszym dniem tygodnia', sql: "select case when :current = TRUNC(:current,'d') then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data musi być pierwszym dniem miesiąca', sql: "select case when :current = TRUNC(:current,'mm') then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data musi być pierwszym dniem kwartału', sql: "select case when :current = TRUNC(:current,'q') then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data musi być pierwszym dniem roku', sql: "select case when :current = TRUNC(:current,'yyyy') then null else 'ERROR' end from dual" },
  { type: 'D', label: 'Data nie może być wcześniejsza od daty dzisiejszej', sql: "select case when trunc(:current) < trunc(sysdate) then null else 'ERROR' end from dual" },
];

// --- definicje -----------------------------------------------------------------------------

async function definitions(s, e) {
  if (!e.form) return [];
  const rows = await db.query(s.pool, `
    select id, nvl(context_name, 'DEFAULT') context_name, attr_name, custom_name, caption, width, required, system_flag,
           sql_default_value, sql_check_procedure, sql_check_message
      from flex_col_usage where form_name = :f
     order by nvl(field_pos_y, 0), nvl(field_pos_x, 0), attr_name`, { f: e.form });
  return rows.filter(r => isAttr(r.ATTR_NAME)).map(r => ({
    id: r.ID, context: r.CONTEXT_NAME, name: r.ATTR_NAME, type: typeOf(r.ATTR_NAME), custom: r.CUSTOM_NAME,
    caption: r.CAPTION, width: r.WIDTH, required: r.REQUIRED === '+', system: r.SYSTEM_FLAG === '+',
    defaultSql: r.SQL_DEFAULT_VALUE || null, checkSql: r.SQL_CHECK_PROCEDURE || null, checkMessage: r.SQL_CHECK_MESSAGE || null,
  }));
}

// definicje dla przeglądarki: zapytania SQL tylko dla projektujących atrybuty (EDIT_FLEX)
function forClient(defs, canDesign) {
  return defs.map(d => ({
    context: d.context, name: d.name, type: d.type, caption: d.caption, width: d.width, required: d.required, system: d.system,
    checkMessage: d.checkMessage, hasDefault: !!d.defaultSql,
    ...(canDesign ? { defaultSql: d.defaultSql, checkSql: d.checkSql, custom: d.custom } : {}),
  }));
}

// kontekst rekordu: nazwa kategorii zasobu (rooms) albo 'DEFAULT'
async function contextOf(s, e, rescatId) {
  if (e.table !== 'rooms') return 'DEFAULT';
  if (!rescatId) return 'DEFAULT';
  const r = (await db.query(s.pool, 'select name from resource_categories where id = :id', { id: Number(rescatId) }))[0];
  return (r && r.NAME) || 'DEFAULT';
}

// --- wartości ------------------------------------------------------------------------------

const toDateStr = v => (v instanceof Date
  ? `${v.getFullYear()}-${String(v.getMonth() + 1).padStart(2, '0')}-${String(v.getDate()).padStart(2, '0')}` : v);

// kolumny atrybutów do listy SELECT (daty jako tekst RRRR-MM-DD)
function selectColumns(table) {
  const out = [];
  for (const t of 'SND') {
    for (let i = 1; i <= MAX_FLEX; i++) {
      const c = `ATTRIB${t}_${String(i).padStart(2, '0')}`;
      out.push(t === 'D' ? `to_char(${table}.${c.toLowerCase()}, 'YYYY-MM-DD') ${c}` : `${table}.${c.toLowerCase()}`);
    }
  }
  return out;
}
const ALL = 'SND'.split('').flatMap(t => Array.from({ length: MAX_FLEX }, (_, i) => `ATTRIB${t}_${String(i + 1).padStart(2, '0')}`));

// wartości atrybutów z formularza -> binds (tylko atrybuty kontekstu rekordu, jak w Delphi zapisywane są pola widoczne);
// sprawdzenie typów, wymaganych pól i warunków poprawności (flexCheckRecord)
async function toBinds(s, e, values, context, full) {
  const defs = (await definitions(s, e)).filter(d => d.context === context);
  const binds = {}, errors = [];
  for (const d of defs) {
    if (!values || !(d.name in values)) {
      if (full && d.required) errors.push(`${d.caption.toUpperCase()} musi zostać uzupełnione`);
      continue;
    }
    let v = values[d.name];
    if (typeof v === 'string') v = v.trim();
    if (v === '' || v === undefined) v = null;
    if (v !== null && d.type === 'N') {
      v = Number(String(v).replace(',', '.'));
      if (!Number.isFinite(v)) { errors.push(`${d.caption.toUpperCase()} musi być liczbą`); continue; }
    }
    if (v !== null && d.type === 'D' && !/^\d{4}-\d{2}-\d{2}$/.test(String(v))) {
      errors.push(`${d.caption.toUpperCase()} jest błędna. Wprowadź prawidłową datę`); continue;
    }
    if (v !== null && d.type === 'S' && String(v).length > 240) { errors.push(`${d.caption.toUpperCase()} może mieć najwyżej 240 znaków`); continue; }
    if (d.required && v === null) { errors.push(`${d.caption.toUpperCase()} musi zostać uzupełnione`); continue; }
    if (d.checkSql && d.checkMessage) {
      let flag = null;
      try {
        const bind = d.type === 'D' && v !== null ? new Date(`${v}T00:00:00`) : v;
        // :current (nazwa z Delphi) to słowo zastrzeżone Oracle (ORA-01745) - wiązane pod inną nazwą
        const sql = d.checkSql.replace(/:current\b/gi, ':cur_val');
        const r = await db.query(s.pool, sql, sql.includes(':cur_val') ? { cur_val: bind } : {});
        flag = r.length ? Object.values(r[0])[0] : null;
      } catch (err) { errors.push(`${d.caption.toUpperCase()} : błąd w warunku poprawności (${err.message})`); continue; }
      if (flag === 'ERROR') { errors.push(`${d.caption.toUpperCase()} : ${d.checkMessage}`); continue; }
    }
    binds[d.name] = v;
  }
  if (errors.length) throw httpError(400, errors.join('\n'));
  return binds;
}

// wartości domyślne atrybutów kontekstu (flexDefaultValues) - zapytania sql_default_value
async function defaults(s, e, context) {
  const out = {};
  for (const d of (await definitions(s, e)).filter(x => x.context === context && x.defaultSql)) {
    try {
      const r = await db.query(s.pool, d.defaultSql);
      if (r.length) out[d.name] = toDateStr(Object.values(r[0])[0]);
    } catch { /* błędna wartość domyślna - pole zostaje puste */ }
  }
  return out;
}

// --- projektowanie atrybutów (tryb projektowania, uprawnienie "Moduł atrybuty" = PLANNERS.EDIT_FLEX) -------------

async function canDesign(s) {
  const r = (await db.query(s.pool, 'select edit_flex from planners where id = :id', { id: s.plannerId }))[0];
  return !!r && r.EDIT_FLEX === '+';
}
async function requireDesign(s) {
  if (!(await canDesign(s))) throw httpError(403, 'Ta funkcja może być uruchamiana tylko przez użytkownika o uprawnieniach "Moduł atrybuty"');
}

// wartość domyślna wpisana przez użytkownika -> zapytanie (getSqlDefaultValue w UFFlexNewAttribute)
function defaultSqlOf(type, text) {
  const t = String(text || '').trim();
  if (!t) return null;
  if (type === 'S') return `select '${t.replace(/'/g, "''")}' from dual`;
  if (type === 'N') {
    const n = Number(t.replace(',', '.'));
    if (!Number.isFinite(n)) throw httpError(400, 'Wartość domyślna musi być liczbą, np. 3.1415926 albo 15922,22.');
    return `select ${n} from dual`;
  }
  const m = /^dzisiaj\s*(?:([+-])\s*(\d+))?$/i.exec(t);
  if (m) return `select trunc(sysdate)${m[1] ? ` ${m[1]} ${Number(m[2])}` : ''} from dual`;
  if (/^\d{4}[.-]\d{2}[.-]\d{2}$/.test(t)) return `select to_date('${t.replace(/-/g, '.')}','yyyy.mm.dd') from dual`;
  throw httpError(400, 'Wartość domyślna daty: np. 2010.02.20, Dzisiaj, Dzisiaj - 1.');
}

// warunek poprawności: gotowy (preset) albo własne zapytanie SELECT z :current (jak pole "Formuła" w Delphi)
function checkSqlOf(type, body) {
  if (body.checkPreset !== undefined && body.checkPreset !== null && body.checkPreset !== '') {
    const p = CHECK_PRESETS[Number(body.checkPreset)];
    if (!p || p.type !== type) throw httpError(400, 'Nieprawidłowy warunek poprawności.');
    return { sql: p.sql, message: String(body.checkMessage || p.label).trim() };
  }
  const sql = String(body.checkSql || '').trim();
  if (!sql) return { sql: null, message: null };
  if (!/^select\b/i.test(sql) || sql.includes(';')) throw httpError(400, 'Formuła musi być pojedynczym zapytaniem SELECT (z :current - wartość pola), np. select case when :current > 0 then null else \'ERROR\' end from dual.');
  const message = String(body.checkMessage || '').trim();
  if (!message) throw httpError(400, 'Wpisz komunikat o błędzie dla warunku poprawności.');
  return { sql, message };
}

async function testDefault(s, sql) {
  if (!sql) return;
  try { await db.query(s.pool, sql); } catch (err) {
    throw httpError(400, `Wprowadzona wartość domyślna dla pola jest błędna. Spróbuj ponownie. Jeżeli nie wiesz co wpisać, zostaw pole puste, wartość będzie można później uzupełnić.\n${err.message}`);
  }
}

// nowy atrybut: pierwsza wolna kolumna danego typu w kontekście (planner_utils.flexGetFieldName)
async function add(s, e, body) {
  await requireDesign(s);
  if (!e.form) throw httpError(400, 'To okno nie ma atrybutów.');
  const type = String(body.type || 'S');
  if (!TYPES[type]) throw httpError(400, 'Nieznany typ pola.');
  const caption = String(body.caption || '').trim();
  if (!caption) throw httpError(400, 'Wprowadź etykietę pola');
  if (caption.length > 240) throw httpError(400, 'Etykieta może mieć najwyżej 240 znaków.');
  const context = String(body.context || 'DEFAULT');
  const width = type === 'D' ? 100 : Math.max(20, Math.min(1000, Number(body.width) || 100));
  const defSql = defaultSqlOf(type, body.default);
  await testDefault(s, defSql);
  const check = checkSqlOf(type, body);
  return db.transaction(s.pool, async conn => {
    const no = (await conn.execute(`select planner_utils.flexGetFieldName(:m, :f, :c, :t) no from dual`,
      { m: MAX_FLEX, f: e.form, c: context, t: type })).rows[0].NO;
    if (!no) throw httpError(409, 'Nie ma już wolnych pozycji do zapisania nowego atrybutu. Sprawdź, czy wszystkie atrybuty, które używasz są na pewno potrzebne');
    const attr = `ATTRIB${type}_${no}`;
    await conn.execute(`
      insert into flex_col_usage (id, form_name, context_name, attr_name, custom_name, caption, width, sql_default_value, required,
                                  sql_check_message, sql_check_procedure, creation_date, created_by, last_update_date, last_updated_by)
      values (flex_col_usage_seq.nextval, :f, :c, :a, :cn, :cap, :w, :d, :r, :cm, :cs, sysdate, user, sysdate, user)`,
    { f: e.form, c: context, a: attr, cn: `CHANGE_ME_${attr}`, cap: caption, w: width, d: defSql, r: body.required ? '+' : '-', cm: check.message, cs: check.sql });
    return { name: attr };
  });
}

// zmiana etykiety, szerokości, wymagalności, wartości domyślnej i warunku (Zaawansowana konfiguracja atrybutów)
async function update(s, e, name, body) {
  await requireDesign(s);
  if (!isAttr(name)) throw httpError(400, 'Nieznany atrybut.');
  const context = String(body.context || 'DEFAULT');
  const d = (await definitions(s, e)).find(x => x.name === name && x.context === context);
  if (!d) throw httpError(404, 'Nie znaleziono atrybutu.');
  const caption = String(body.caption ?? d.caption).trim();
  if (!caption) throw httpError(400, 'Wprowadź etykietę pola');
  const width = d.type === 'D' ? d.width : Math.max(20, Math.min(1000, Number(body.width) || d.width || 100));
  // wartość domyślna: 'default' - tekst do przeliczenia; brak klucza - bez zmian
  let defSql = d.defaultSql;
  if ('default' in body) { defSql = defaultSqlOf(d.type, body.default); await testDefault(s, defSql); }
  let check = { sql: d.checkSql, message: d.checkMessage };
  if ('checkSql' in body || 'checkPreset' in body) check = checkSqlOf(d.type, body);
  else if ('checkMessage' in body && check.sql) check.message = String(body.checkMessage || '').trim() || check.message;
  await db.transaction(s.pool, async conn => {
    await conn.execute(`
      update flex_col_usage set caption = :cap, width = :w, required = :r, sql_default_value = :d,
             sql_check_procedure = :cs, sql_check_message = :cm, last_update_date = sysdate, last_updated_by = user
       where id = :id`,
    { cap: caption, w: width, r: (body.required ?? d.required) ? '+' : '-', d: defSql, cs: check.sql, cm: check.message, id: d.id });
  });
}

async function remove(s, e, name, context) {
  await requireDesign(s);
  const d = (await definitions(s, e)).find(x => x.name === name && x.context === (context || 'DEFAULT'));
  if (!d) throw httpError(404, 'Nie znaleziono atrybutu.');
  if (d.system) throw httpError(403, 'Atrybutu systemowego nie można usunąć.');
  await db.transaction(s.pool, async conn => { await conn.execute('delete from flex_col_usage where id = :id', { id: d.id }); });
}

module.exports = {
  MAX_FLEX, ALL, TYPES, CHECK_PRESETS, isAttr, definitions, forClient, contextOf, selectColumns, toBinds, defaults,
  canDesign, add, update, remove,
};
