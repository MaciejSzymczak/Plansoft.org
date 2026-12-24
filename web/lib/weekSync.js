// Synchronizacja tygodni (przycisk "Synchronizacja tygodni" w układzie tygodniowym; w Delphi: WeekSync + UWeekSync.pas).
// Zmiany zajęć w bieżącym tygodniu są powtarzane w pozostałych WIDOCZNYCH tygodniach okresu (PERIODS.ATTRIBS_13,
// znak na tydzień od poniedziałku tygodnia początku okresu, '-' = ukryty, wzorzec powtarzany) - na zasadzie wszystko
// albo nic (jedna transakcja). Termin w innym tygodniu = ten sam dzień tygodnia i godzina, o ile mieści się w okresie.
// Zmiana trafia do każdego widocznego tygodnia bez względu na to, co w nim jest:
//   - odpowiedniki zajęcia (counterparts) = wszystko, co w tym samym terminie zajmuje komórki zajęcia w bieżącym
//     układzie (te same wykładowcy / grupy / zasoby - wg rodzaju obiektów w kolumnach), a także zajęcia identyczne;
//     są zastępowane (edycja, zmiana) albo usuwane (usunięcie, przesunięcie),
//   - nowa wersja zajęcia powstaje także w tygodniach, w których komórka była pusta,
// z kontrolą konfliktów, uprawnień, właściciela i dni wolnych (terminy z CLASSES_ALLOWED = '-' są pomijane).
'use strict';
const db = require('./db');

const plaId = s => s.roleId || s.plannerId;
const httpError = (status, message) => Object.assign(new Error(message), { status });
const isoDate = v => /^\d{4}-\d{2}-\d{2}$/.test(v || '');
const T = iso => Date.parse(iso + 'T00:00:00Z');
const iso = t => new Date(t).toISOString().slice(0, 10);
const DAY = 864e5;
const mondayOf = isoDay => { const t = T(isoDay); return t - ((new Date(t).getUTCDay() + 6) % 7) * DAY; };
const splitIds = v => String(v || '').split(';').map(Number).filter(n => n > 0);
const sameSet = (a, b) => a.length === b.length && a.every(x => b.includes(x));
const TABLES = { L: ['lec_cla', 'lec_id', 'CALC_LEC_IDS'], G: ['gro_cla', 'gro_id', 'CALC_GRO_IDS'], S: ['rom_cla', 'rom_id', 'CALC_ROM_IDS'] };

// kontekst synchronizacji dla żądania; null - bez synchronizacji.
// body.sync = { week: poniedziałek bieżącego tygodnia (YYYY-MM-DD), type: L | G | S (obiekty w kolumnach) }
async function context(s, periodId, sync) {
  if (!sync || !isoDate(sync.week) || !TABLES[sync.type]) return null;
  const per = (await db.query(s.pool, `
    select id, to_char(date_from, 'YYYY-MM-DD') date_from, to_char(date_to, 'YYYY-MM-DD') date_to, attribs_13
      from periods where id = :id and id in (select per_id from per_pla where pla_id = :pla)`, { id: Number(periodId), pla: plaId(s) }))[0];
  if (!per) throw httpError(404, 'Nie znaleziono okresu lub brak uprawnień.');
  const week = mondayOf(sync.week);
  const first = mondayOf(per.DATE_FROM), last = mondayOf(per.DATE_TO);
  if (week < first || week > last) throw httpError(400, 'Synchronizacja tygodni: bieżący tydzień nie należy do okresu.');
  const vis = per.ATTRIBS_13 || '';
  const offsets = [];   // przesunięcia (dni) pozostałych widocznych tygodni względem bieżącego
  for (let m = first, i = 0; m <= last; m += 7 * DAY, i++) {
    if (m === week || (vis && vis[i % vis.length] === '-')) continue;
    offsets.push(Math.round((m - week) / DAY));
  }
  const blocked = new Set((await db.query(s.pool, `
    select to_char(day, 'YYYY-MM-DD') day, hour from holiday_days where per_id = :p and classes_allowed = '-'`, { p: per.ID }))
    .map(r => r.DAY + '|' + r.HOUR));
  return {
    type: sync.type, week, from: per.DATE_FROM, to: per.DATE_TO, offsets, blocked,
    weeks: offsets.length,
    // termin należy do bieżącego tygodnia
    inWeek: date => isoDate(date) && mondayOf(date) === week,
    // ten sam termin w pozostałych widocznych tygodniach (w okresie); skipBlocked - bez dni wolnych
    otherDays(date, hour, skipBlocked) {
      const out = [];
      for (const off of offsets) {
        const d = iso(T(date) + off * DAY);
        if (d < per.DATE_FROM || d > per.DATE_TO) continue;   // tydzień niepełny (początek / koniec okresu)
        if (skipBlocked && blocked.has(d + '|' + hour)) continue;
        out.push(d);
      }
      return out;
    },
  };
}

// komórki zaznaczenia muszą leżeć w bieżącym tygodniu
function checkInWeek(ctx, dates) {
  if (dates.some(d => !ctx.inWeek(d))) throw httpError(400, 'Synchronizacja tygodni: zaznaczone terminy muszą leżeć w bieżącym tygodniu.');
}

// odpowiedniki zajęć w pozostałych widocznych tygodniach. rows: zajęcia z kolumnami ID, DAY (YYYY-MM-DD), HOUR,
// SUB_ID, FOR_ID, OWNER, CALC_LEC_IDS, CALC_GRO_IDS, CALC_ROM_IDS. Wynik: Map(id zajęcia -> [wiersze odpowiedników])
async function counterparts(s, ctx, rows) {
  const out = new Map();
  if (!ctx) return out;
  const [table, col, idsCol] = TABLES[ctx.type];
  for (const r of rows) {
    const days = ctx.otherDays(r.DAY, r.HOUR, false);
    const found = new Set();
    if (days.length) {
      const binds = { h: r.HOUR };
      const d = days.map((v, j) => { binds['d' + j] = v; return `to_date(:d${j}, 'YYYY-MM-DD')`; }).join(',');
      const objs = splitIds(r[idsCol]);
      // komórki zajęcia: zajęcia tych samych obiektów (wg kolumn) w tym samym terminie
      if (objs.length) {
        const res = objs.map((v, j) => { binds['o' + j] = v; return ':o' + j; }).join(',');
        for (const x of await db.query(s.pool, `select distinct cla_id from ${table} where ${col} in (${res}) and day in (${d}) and hour = :h`, binds)) found.add(x.CLA_ID);
        objs.forEach((v, j) => delete binds['o' + j]);
      }
      // zajęcia identyczne (te same przedmiot, forma, właściciel, wykładowcy, grupy i zasoby)
      binds.f = r.FOR_ID; binds.o = r.OWNER || '';
      for (const x of await db.query(s.pool, `
        select id, calc_lec_ids, calc_gro_ids, calc_rom_ids, sub_id from classes
         where day in (${d}) and hour = :h and for_id = :f and nvl(owner, ' ') = nvl(:o, ' ')`, binds)) {
        if ((x.SUB_ID || 0) === (r.SUB_ID || 0) && sameSet(splitIds(x.CALC_LEC_IDS), splitIds(r.CALC_LEC_IDS))
          && sameSet(splitIds(x.CALC_GRO_IDS), splitIds(r.CALC_GRO_IDS)) && sameSet(splitIds(x.CALC_ROM_IDS), splitIds(r.CALC_ROM_IDS))) found.add(x.ID);
      }
    }
    found.delete(r.ID);
    out.set(r.ID, [...found]);
  }
  // dane odpowiedników
  const all = [...new Set([...out.values()].flat())];
  const byId = new Map();
  for (let i = 0; i < all.length; i += 500) {
    const binds = {};
    const list = all.slice(i, i + 500).map((v, j) => { binds['c' + j] = v; return ':c' + j; }).join(',');
    for (const x of await db.query(s.pool, `
      select id, to_char(day, 'YYYY-MM-DD') day, hour, owner, sub_id, for_id, calc_lec_ids, calc_gro_ids, calc_rom_ids
        from classes where id in (${list})`, binds)) byId.set(x.ID, x);
  }
  for (const [k, v] of out) out.set(k, v.map(id => byId.get(id)).filter(Boolean));
  return out;
}

module.exports = { context, checkInWeek, counterparts };
