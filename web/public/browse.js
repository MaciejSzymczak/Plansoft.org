// Okno słownika (wspólny trzon jak TFBrowseParent w Delphi): wykładowcy, grupy, zasoby.
// Lista z wyszukiwaniem, filtrami i sortowaniem; obok formularz rekordu; dodaj/kopiuj/zapisz/usuń; hierarchia.
import { excelButton, downloadXlsx, readXlsx } from './xlsx.js';
import { withProgress } from './progress.js';

function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined && text !== null) e.textContent = text;
  return e;
}
function button(text, cls, onClick, title) {
  const b = el('button', cls || 'secondary small', text);
  b.type = 'button';
  if (title) b.title = title;
  b.addEventListener('click', onClick);
  return b;
}

export class BrowseWindow {
  // onShowClasses(field, item) - przycisk "Zajęcia" (lista zajęć obiektu, jak CLASSESShowModalAsBrowser w Delphi)
  constructor({ api, onChanged, onShowClasses }) {
    this.api = api;
    this.onChanged = onChanged || (() => {});
    this.onShowClasses = onShowClasses || null;
    this.dialog = el('dialog', 'browse');
    document.body.append(this.dialog);
    this.dialog.addEventListener('close', () => { this.dialog.innerHTML = ''; });
  }

  // selectId - rekord do zaznaczenia po otwarciu (np. "Szczegóły" w organizatorze listy);
  // preset - filtry listy: { org } jednostka organizacyjna, { filter } np. kategoria zasobu (przyciski BUpdChild w Delphi)
  async open(type, selectId, preset) {
    this.type = type;
    this.meta = await this.api(`browse/${type}/meta`);
    this.lookups = {};
    for (const f of this.meta.fields.filter(x => x.type === 'lookup')) await this.loadLookup(f.lookup);
    if (this.meta.filter) await this.loadLookup(this.meta.filter.lookup);
    await this.loadLookup('ORG');
    if (this.meta.attrContextByCategory) await this.loadLookup('RESCAT');
    this.sort = null; this.dir = 'asc';
    this.rows = []; this.current = null; this.mode = 'view';
    this.selected = new Set(); this.anchor = null; this.design = false;
    this.build();
    if (preset && preset.org && this.meta.hasOrg) this.org.value = String(preset.org);
    if (preset && preset.filter && this.filter) this.filter.value = String(preset.filter);
    if (!this.dialog.open) this.dialog.showModal();
    this.search.focus();
    await this.refresh(selectId);
  }

  async loadLookup(name) {
    if (!this.lookups[name]) this.lookups[name] = await this.api(`lookup/${name}`);
  }

  // --- układ okna ---------------------------------------------------------------------------
  build() {
    const d = this.dialog, m = this.meta;
    d.innerHTML = '';
    const head = el('div', 'b-head');
    head.append(el('h2', '', m.title), el('span', 'spacer'), button('×', 'link close', () => d.close(), 'Zamknij (Esc)'));

    const bar = el('div', 'b-bar');
    this.search = el('input');
    this.search.type = 'search';
    this.search.placeholder = 'Dowolna fraza (kilka fraz oddziel przecinkiem)';
    let t;
    this.search.addEventListener('input', () => { clearTimeout(t); t = setTimeout(() => this.refresh(), 300); });
    bar.append(this.search);
    if (m.filter) {
      this.filter = this.select(this.lookups[m.filter.lookup], '', `${m.filter.label}: wszystkie`);
      this.filter.title = m.filter.label;
      this.filter.addEventListener('change', () => this.refresh());
      bar.append(this.filter);
    }
    this.org = this.select(this.lookups.ORG, '', 'Jedn. org.: wszystkie');
    this.org.title = 'Jednostka organizacyjna (z podrzędnymi)';
    this.org.addEventListener('change', () => this.refresh());
    if (m.hasOrg) bar.append(this.org);
    this.toggle = null;
    if (m.toggle) {
      const l = el('label', 'check');
      this.toggle = el('input'); this.toggle.type = 'checkbox';
      this.toggle.addEventListener('change', () => this.refresh());
      l.append(this.toggle, ' ' + m.toggle.label);
      bar.append(l);
    }

    const tools = el('div', 'b-tools');
    this.bAdd = button('Dodaj', 'secondary small', () => this.startInsert(false));
    this.bCopy = button('Kopiuj', 'secondary small', () => this.startInsert(true), 'Nowy rekord na podstawie zaznaczonego');
    this.bDelete = button('Usuń', 'secondary small danger', () => this.askDelete());
    this.bAdd.disabled = this.bCopy.disabled = !m.canInsert;
    if (!m.canInsert) this.bAdd.title = this.bCopy.title = 'Dane są zasilane z innego systemu (integracja)';
    this.count = el('span', 'muted');
    tools.append(this.bAdd, this.bCopy, this.bDelete, button('Odśwież', 'secondary small', () => this.refresh()),
      excelButton(() => this.exportExcel()));
    // "Edytuj zestaw" (FMassUpdateSUB): e-mail o zmianach dla zaznaczonych rekordów
    if (m.massNotifications) tools.append(button('Edytuj zestaw', 'secondary small', () => this.massNotifications(),
      'Email o zmianach w rozkładach dla zaznaczonych rekordów (zaznaczanie: Ctrl+kliknięcie, Shift+kliknięcie)'));
    // "Pobierz z Excel" (FMassImport)
    if (m.massImport) tools.append(button('Pobierz z Excel', 'secondary small', () => this.importExcel(), 'Import rekordów z pliku Excel według szablonu'));
    // tryb projektowania atrybutów (BFlexDesignMode; uprawnienie "Moduł atrybuty")
    if (m.canDesignAttributes) {
      this.bDesign = button('Atrybuty', 'secondary small', () => this.toggleDesign(), 'Tryb projektowania atrybutów: dodawanie, zmiana i usuwanie pól definiowanych przez użytkownika');
      this.bDesign.setAttribute('aria-pressed', 'false');
      tools.append(this.bDesign);
    }
    // siatka godzinowa: "Utwórz typową siatkę" (bdelpopup w FBrowseGRIDS) - zastępuje wszystkie godziny siatki
    if (m.presets) {
      const sel = el('select', 'b-presets');
      sel.title = 'Usuwa wszystkie godziny siatki i tworzy nowe według wzoru';
      sel.append(new Option('Utwórz typową siatkę…', ''), ...m.presets.map(p => new Option(p.label, p.code)));
      sel.disabled = !m.canInsert;
      sel.addEventListener('change', () => { const v = sel.value; sel.value = ''; if (v) this.askPreset(m.presets.find(p => p.code === v)); });
      tools.append(sel);
    }
    tools.append(el('span', 'spacer'), this.count);

    const body = el('div', 'b-body');
    this.listWrap = el('div', 'b-list');
    this.formWrap = el('div', 'b-form');
    body.append(this.listWrap, this.formWrap);
    d.append(head, bar, tools, body);
    d.onkeydown = e => {
      if (e.key === 'Escape' && this.mode !== 'view') { e.preventDefault(); this.cancelEdit(); }
    };
  }

  select(items, value, emptyLabel) {
    const s = el('select');
    s.append(new Option(emptyLabel || '', ''));
    for (const i of items || []) s.append(new Option(i.name, i.code));
    s.value = value === null || value === undefined ? '' : String(value);
    return s;
  }

  // --- lista ---------------------------------------------------------------------------------
  async refresh(selectId) {
    const q = new URLSearchParams({ q: this.search.value.trim() });
    if (this.filter && this.filter.value) q.set('filter', this.filter.value);
    if (this.org.value && this.meta.hasOrg) q.set('org', this.org.value);
    if (this.toggle && this.toggle.checked) q.set('toggle', '1');
    if (this.sort) { q.set('sort', this.sort); q.set('dir', this.dir); }
    this.selected.clear();
    try {
      this.rows = await withProgress(this.listWrap, 'Wczytywanie…', () => this.api(`browse/${this.type}?${q}`), [], 300);
    } catch (e) { this.listWrap.textContent = e.message; return; }
    this.count.textContent = `${this.rows.length} ${this.rows.length === 2000 ? '(pierwsze 2000)' : ''}`.trim();
    const keep = selectId || (this.current && this.current.id);
    this.renderList();
    const row = this.rows.find(r => r.id === keep) || this.rows[0];
    if (this.mode === 'view') this.showRecord(row || null);
  }

  renderList() {
    const cols = this.listColumns();
    const table = el('table');
    const thead = el('thead'), tr = el('tr');
    tr.append(el('th', 'lock', ''));
    for (const c of cols) {
      const th = el('th', '', c.label + (this.sort === c.name ? (this.dir === 'asc' ? ' ▲' : ' ▼') : ''));
      th.title = 'Sortuj';
      th.addEventListener('click', () => {
        this.dir = this.sort === c.name && this.dir === 'asc' ? 'desc' : 'asc';
        this.sort = c.name;
        this.refresh();
      });
      tr.append(th);
    }
    thead.append(tr);
    const tbody = el('tbody');
    for (const r of this.rows) {
      const row = el('tr');
      row.dataset.id = r.id;
      const lock = el('td', 'lock', r.readOnly ? '🔒' : '');
      if (r.readOnly) lock.title = 'Tylko do odczytu';
      row.append(lock);
      for (const c of cols) row.append(this.listCell(c, r));
      // kliknięcie - rekord w formularzu; Ctrl+kliknięcie - dodaj/usuń z zaznaczenia; Shift+kliknięcie - zakres (jak Grid.SelectedRows)
      row.addEventListener('click', ev => {
        if (this.mode !== 'view') return;
        if (ev.ctrlKey || ev.metaKey) this.toggleSelected(r);
        else if (ev.shiftKey) this.selectRange(r);
        else { this.selected.clear(); this.anchor = r.id; this.showRecord(r); }
        this.markSelected();
      });
      row.addEventListener('dblclick', () => { if (this.mode === 'view') this.showRecord(r, true); });
      tbody.append(row);
    }
    table.append(thead, tbody);
    this.listWrap.innerHTML = '';
    this.listWrap.append(table);
    this.markCurrent();
  }

  listCell(c, r) {
    const v = r.values[c.name];
    const td = el('td');
    if (c.attr) { td.textContent = v ?? ''; if (c.type === 'N') td.className = 'num'; return td; }
    if (c.type === 'colour') { const sw = el('span', 'swatch'); if (v) sw.style.background = v; td.append(sw); return td; }
    if (c.type === 'check') { td.textContent = v === '+' ? '✓' : ''; return td; }
    const f = this.meta.fields.find(x => x.name === c.name);
    td.textContent = f && f.type === 'lookup' ? (r.display[c.name] ?? v ?? '') : (v ?? '');
    if (typeof v === 'string' && v.length > 40) td.title = v;
    return td;
  }

  markCurrent() {
    this.listWrap.querySelectorAll('tr.current').forEach(r => r.classList.remove('current'));
    if (!this.current) return;
    const row = this.listWrap.querySelector(`tr[data-id="${this.current.id}"]`);
    if (row) { row.classList.add('current'); row.scrollIntoView({ block: 'nearest' }); }
    this.markSelected();
  }

  // --- formularz rekordu ----------------------------------------------------------------------
  showRecord(r, focus) {
    this.current = r;
    this.mode = 'view';
    this.markCurrent();
    this.bCopy.disabled = !this.meta.canInsert || !r;
    this.bDelete.disabled = !this.meta.canDelete || !r || (r.readOnly && this.selected.size < 2);
    this.renderForm(r ? r.values : null, r && r.readOnly);
    if (focus) { const i = this.formWrap.querySelector('input:not([disabled]), textarea:not([disabled])'); if (i) i.focus(); }
  }

  startInsert(copy) {
    const base = copy && this.current ? { ...this.current.values } : {};
    if (copy) { delete base.INTEGRATION_ID; delete base.ID; }
    else {
      for (const f of this.meta.fields) if (f.default !== undefined) base[f.name] = f.default;
      // jak DefaultValues w Delphi: jednostka i rodzaj/typ/kategoria z filtrów listy
      if (this.org && this.org.value && this.meta.fields.some(f => f.name === 'ORGUNI_ID')) base.ORGUNI_ID = Number(this.org.value);
      if (this.filter && this.filter.value && this.meta.filter && this.meta.fields.some(f => f.name === this.meta.filter.name)) {
        const fl = this.meta.fields.find(f => f.name === this.meta.filter.name);
        base[fl.name] = /^\d+$/.test(this.filter.value) && fl.lookup !== 'GROUP_TYPE' && fl.lookup !== 'FORM_KIND' ? Number(this.filter.value) : this.filter.value;
      }
    }
    this.mode = 'insert';
    this.selected.clear();
    this.listWrap.querySelectorAll('tr.current').forEach(r => r.classList.remove('current'));
    this.renderForm(base, false);
    const i = this.formWrap.querySelector('input, textarea, select');
    if (i) i.focus();
    if (!copy) this.fillAttrDefaults();
  }

  cancelEdit() { this.mode = 'view'; this.showRecord(this.current); }

  renderForm(values, readOnly) {
    const w = this.formWrap;
    w.innerHTML = '';
    if (!values) { w.append(el('p', 'muted pad', 'Brak rekordów.')); return; }
    const form = el('form', 'b-fields');
    form.noValidate = true;
    const title = el('h3', '', this.mode === 'insert' ? `Nowy rekord: ${this.meta.one}` : (readOnly ? 'Rekord tylko do odczytu' : 'Edycja'));
    form.append(title);
    if (this.mode !== 'insert' && values.ID) form.append(el('div', 'muted small-text', `Id: ${values.ID}`));
    this.inputs = {};
    let group = null;
    for (const f of this.meta.fields) {
      if (f.group && f.group !== group) form.append(el('div', 'b-group', f.group));
      group = f.group || null;
      const lb = el('label', 'b-field' + (f.type === 'check' ? ' check' : '') + (f.group ? ' in-group' : ''));
      const caption = el('span', '', f.label + (f.required ? ' *' : ''));
      let input;
      const v = values[f.name];
      if (f.type === 'textarea') { input = el('textarea'); input.rows = 3; input.value = v ?? ''; }
      else if (f.type === 'colour') { input = el('input'); input.type = 'color'; input.value = v || '#ffffff'; input.dataset.empty = v ? '' : '1'; input.addEventListener('input', () => { input.dataset.empty = ''; }); }
      else if (f.type === 'check') { input = el('input'); input.type = 'checkbox'; input.checked = v === '+'; }
      else if (f.type === 'lookup') {
        input = this.select(this.lookups[f.lookup], v, '');
        // bieżąca wartość spoza listy (np. autoryzacja innego planisty) - pokazana, żeby nie zginęła przy zapisie
        if (v !== null && v !== undefined && v !== '' && ![...input.options].some(o => o.value === String(v))) {
          input.append(new Option(this.current && this.current.display && this.current.display[f.name] || `#${v}`, String(v)));
          input.value = String(v);
        }
        // zasoby: atrybuty zależą od kategorii (flexSetContextNameInFormView) - zmiana kategorii = inne pola
        if (f.name === 'RESCAT_ID' && this.meta.attrContextByCategory) input.addEventListener('change', () => this.renderAttributes());
      }
      else if (f.type === 'weeks' || f.type === 'rows') {
        // widoczność tygodni / wierszy (WEEK_VISIBILITY_BTN, HIDE_ROWS_BTN): tekst +/- i wybór z listy
        input = el('input'); input.value = v ?? ''; input.className = 'b-vis';
        const pick = button('…', 'secondary small b-vis-btn', () => (f.type === 'weeks' ? this.pickWeeks(input) : this.pickRows(input)),
          f.type === 'weeks' ? 'Widoczność tygodni - wybierz z listy' : 'Widoczność wierszy - wybierz z listy');
        pick.disabled = !!readOnly;
        const box = el('span', 'b-vis-box');
        box.append(input, pick);
        input.disabled = !!readOnly;
        this.inputs[f.name] = input;
        if (f.hint) lb.title = f.hint;
        lb.append(caption, box);
        form.append(lb);
        continue;
      }
      else {
        input = el('input');
        if (f.type === 'number') { input.type = 'number'; input.step = '1'; }
        if (f.type === 'date') input.type = 'date';
        input.value = v ?? '';
      }
      if (f.max && 'maxLength' in input && f.type !== 'number' && f.type !== 'date') input.maxLength = f.max;
      if (f.hint) lb.title = f.hint;
      input.disabled = !!readOnly || (f.adminOnly && !this.meta.admin);
      if (f.adminOnly && !this.meta.admin) lb.title = 'Ta funkcja jest dostępna tylko dla administratora systemu';
      this.inputs[f.name] = input;
      if (f.type === 'check') lb.append(input, caption);
      else if (f.autoId || f.type === 'map') {
        // "Automatycznie" (BABBREVIATIONClick: skrót = Id) / lokalizacja z podglądem na mapie (google_locationEnter)
        const box = el('span', 'b-vis-box');
        box.append(input);
        if (f.autoId && !readOnly) {
          box.append(button('Automatycznie', 'secondary small', () => {
            input.value = this.mode === 'insert' ? '#ID' : String(this.current.id);
            input.title = this.mode === 'insert' ? 'Skrót = Id nowego rekordu (nadawany przy zapisie)' : '';
          }, 'Skrót = Id rekordu'));
        }
        if (f.type === 'map') {
          const a = el('a', 'small-text', 'Pokaż na mapie');
          a.target = '_blank'; a.rel = 'noopener';
          const upd = () => { const q = input.value.trim(); a.hidden = !q; a.href = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(q)}`; };
          input.addEventListener('input', upd); upd();
          box.append(a);
        }
        lb.append(caption, box);
      } else lb.append(caption, input);
      form.append(lb);
    }
    // atrybuty (pola definiowane przez użytkownika, FlexPanel w Delphi)
    this.attrBox = el('div', 'b-attrs');
    this.attrInputs = {};
    this.attrValues = values;
    this.attrReadOnly = !!readOnly;
    form.append(this.attrBox);
    this.renderAttributes();
    this.formError = el('p', 'error', '');
    this.formError.hidden = true;
    const actions = el('div', 'b-actions');
    if (!readOnly) {
      const save = button(this.mode === 'insert' ? 'Dodaj' : 'Zapisz', 'primary', () => this.save());
      save.type = 'submit';
      actions.append(save);
      if (this.mode === 'insert') actions.append(button('Anuluj', 'secondary', () => this.cancelEdit()));
    }
    // przyciski rekordu (BUpdChild w Delphi): Zajęcia, Dostęp, Utwórz tygodnie, Tematy zajęć
    if (this.mode !== 'insert' && this.current && !this.single) {
      const m = this.meta, r = this.current;
      if (m.classesField && this.onShowClasses) actions.append(button('Zajęcia', 'secondary', () => this.onShowClasses(m.classesField, { id: r.id, name: this.recordName(r) }), 'Lista zajęć tego obiektu (Raportowanie)'));
      if (m.sharing) actions.append(button('Dostęp', 'secondary', () => this.openSharing(r, false), 'Kto może widzieć i zmieniać ten rekord (współdzielenie)'));
      if (m.weeks && !r.values.SUB_PERIOD_PARENT && !readOnly) actions.append(button('Utwórz tygodnie', 'secondary', () => this.askWeeks(r), 'Tygodniowe okresy dla tego okresu'));
      if (m.topics) actions.append(button('Tematy zajęć (sylabus)…', 'secondary', () => this.openTopics(r, readOnly), 'Lista tematów zajęć przedmiotu - jeden temat na spotkanie'));
      // okna rekordów tej jednostki / kategorii - w nowym oknie nad bieżącym (jak modalne okna w Delphi)
      for (const c of m.children || []) {
        actions.append(button(c.label, 'secondary', () => {
          const w = new BrowseWindow({ api: this.api, onChanged: this.onChanged, onShowClasses: this.onShowClasses });
          w.dialog.addEventListener('close', () => w.dialog.remove());
          w.open(c.type, null, c.how === 'filter' ? { filter: r.id } : { org: r.id }).catch(e => this.showError(e.message));
        }, `${c.label}: ${this.recordName(r)}`));
      }
    }
    form.append(this.formError, actions);
    form.addEventListener('submit', e => { e.preventDefault(); this.save(); });
    w.append(form);
    // 2026-12: Zależności nad przestarzałymi zależnościami nadrzędny / podrzędny (jak w Delphi)
    if (this.meta.exclusions && this.mode !== 'insert' && this.current) this.renderExclusions(w, readOnly);
    if (this.meta.hierarchy && this.mode !== 'insert' && this.current) this.renderHierarchy(w, readOnly);
  }

  // --- okna "Widoczność tygodni" (FWeekVisibility) i "Widoczność wierszy" (FHideRows) -------------------
  // lista z polami wyboru: zaznaczone = widoczne; wynik jako znaki +/- (tydzień lub godzina siatki po kolei)
  visDialog(title, items, onOk) {
    const d = el('dialog', 'vis-dialog');
    const head = el('div', 'b-head');
    head.append(el('h2', '', title), el('span', 'spacer'), button('×', 'link close', () => d.close()));
    const tools = el('div', 'vis-tools');
    const list = el('div', 'vis-list');
    const boxes = items.map(it => {
      const l = el('label', 'check vis-row'); const cb = el('input'); cb.type = 'checkbox'; cb.checked = it.checked;
      l.append(cb, ' ' + it.label); list.append(l); return cb;
    });
    tools.append(button('Zaznacz wszystkie', 'link', () => boxes.forEach(b => { b.checked = true; })),
      button('Odznacz wszystkie', 'link', () => boxes.forEach(b => { b.checked = false; })));
    const actions = el('div', 'b-actions vis-actions');
    actions.append(button('OK', 'primary', () => { onOk(boxes.map(b => b.checked)); d.close(); }), button('Anuluj', 'secondary', () => d.close()));
    d.append(head, tools, list, actions);
    d.addEventListener('close', () => d.remove());
    document.body.append(d);
    d.showModal();
    if (boxes[0]) boxes[0].focus();
  }
  pickWeeks(input) {
    const df = this.inputs.DATE_FROM && this.inputs.DATE_FROM.value, dt = this.inputs.DATE_TO && this.inputs.DATE_TO.value;
    if (!df || !dt) return this.showError('Wpisz daty okresu.');
    const day = 864e5, monday = s => { const t = Date.parse(s + 'T00:00:00Z'); return t - ((new Date(t).getUTCDay() + 6) % 7) * day; };
    const start = monday(df), n = Math.floor((monday(dt) - start) / (7 * day)) + 1;
    if (n > 40) return this.showError(`Ukrywanie tygodni jest dostępne maksymalnie dla 40 tygodni (1 rok). Ten okres obejmuje ${n} tygodni.`);
    const fmt = t => { const x = new Date(t); return `${String(x.getUTCDate()).padStart(2, '0')}.${String(x.getUTCMonth() + 1).padStart(2, '0')}.${x.getUTCFullYear()}`; };
    const s = input.value.trim();
    const items = Array.from({ length: n }, (_, i) => ({
      label: `Tydzień ${i + 1}:   ${fmt(start + i * 7 * day)} - ${fmt(start + (i * 7 + 6) * day)}`,
      checked: !s || s[i % s.length] !== '-',
    }));
    this.visDialog('Widoczność tygodni', items, v => { input.value = v.map(x => (x ? '+' : '-')).join(''); });
  }
  async pickRows(input) {
    const n = Number(this.inputs.HOURS_PER_DAY && this.inputs.HOURS_PER_DAY.value) || 60;
    let hours;
    try { hours = (await this.api('lookup/GRID_HOURS')).filter(h => h.code <= n); } catch (e) { return this.showError(e.message); }
    const s = input.value.trim();
    const items = hours.map(h => ({ no: h.code, label: h.name || String(h.code), checked: !s || s[(h.code - 1) % s.length] !== '-' }));
    this.visDialog('Widoczność wierszy', items, v => {
      const max = Math.max(0, ...items.map(i => i.no));
      const out = Array(max).fill('+');
      items.forEach((it, i) => { if (!v[i]) out[it.no - 1] = '-'; });
      input.value = out.join('');
    });
  }

  // --- jeden rekord (PERIODSShowModalAsSingleRecord(aedit) - przycisk EditPeriod) ---------------------
  async openRecord(type, id) {
    this.type = type;
    this.single = true;
    this.meta = await this.api(`browse/${type}/meta`);
    this.lookups = {};
    for (const f of this.meta.fields.filter(x => x.type === 'lookup')) await this.loadLookup(f.lookup);
    const r = await this.api(`browse/${type}/${id}`);
    const d = this.dialog;
    d.innerHTML = '';
    d.classList.add('single');
    const head = el('div', 'b-head');
    head.append(el('h2', '', `${this.meta.one[0].toUpperCase()}${this.meta.one.slice(1)}: ${r.values.NAME || ''}`), el('span', 'spacer'), button('×', 'link close', () => d.close(), 'Zamknij (Esc)'));
    this.formWrap = el('div', 'b-form');
    d.append(head, this.formWrap);
    this.current = r; this.mode = 'view';
    this.renderForm(r.values, r.readOnly);
    d.addEventListener('close', () => { this.single = false; d.classList.remove('single'); }, { once: true });
    if (!d.open) d.showModal();
    const i = this.formWrap.querySelector('input:not([disabled])'); if (i) i.focus();
  }

  formValues() {
    const out = {};
    for (const f of this.meta.fields) {
      const i = this.inputs[f.name];
      if (f.type === 'check') out[f.name] = i.checked ? '+' : '-';
      else if (f.type === 'colour') out[f.name] = i.dataset.empty ? null : i.value;
      else out[f.name] = i.value;
    }
    for (const [name, i] of Object.entries(this.attrInputs || {})) out[name] = i.value;
    return out;
  }

  async save() {
    const values = this.formValues();
    const missing = this.meta.fields.find(f => f.required && !String(values[f.name] ?? '').trim());
    if (missing) return this.showError(`Wypełnij pole „${missing.label}”.`, missing.name);
    const missingAttr = (this.attrDefs || []).find(d => d.required && !String(values[d.name] ?? '').trim());
    if (missingAttr) { this.showError(`${missingAttr.caption.toUpperCase()} musi zostać uzupełnione`); this.attrInputs[missingAttr.name].focus(); return; }
    const inserting = this.mode === 'insert';
    try {
      const r = inserting
        ? await withProgress(this.formWrap, 'Zapisywanie…', () => this.api(`browse/${this.type}`, { values }), [], 150)
        : await withProgress(this.formWrap, 'Zapisywanie…', () => this.api(`browse/${this.type}/${this.current.id}`, { values }, 'PUT'), [], 150);
      this.mode = 'view';
      this.current = r;
      if (this.single) { this.dialog.close(); this.onChanged(this.type); return; }
      await this.refresh(r.id);
      this.flash(inserting ? 'Dodano.' : 'Zapisano.');
      this.onChanged(this.type);
      // nowy rekord: komu go udostępnić (AfterPost: FSharing.init('I', ...)) - gdy jest komu
      if (inserting && this.meta.sharing && this.meta.canEditPermissions) this.openSharing(r, true, true);
    } catch (e) { this.showError(e.message); }
  }

  showError(text, field) {
    this.formError.textContent = text;
    this.formError.hidden = false;
    if (field && this.inputs[field]) this.inputs[field].focus();
  }

  flash(text) {
    const p = el('p', 'b-flash', text);
    this.formWrap.prepend(p);
    setTimeout(() => p.remove(), 2500);
  }

  // usuwanie z potwierdzeniem w oknie (bez okienek przeglądarki)
  askDelete() {
    if (this.selected.size > 1) return this.askDeleteMany();
    if (!this.current) return;
    const r = this.current;
    const box = el('div', 'b-confirm');
    box.append(el('p', '', `Czy na pewno chcesz usunąć rekord ${this.recordName(r)}?`));
    const yes = button('Usuń', 'primary danger', async () => {
      try {
        await withProgress(this.listWrap, 'Usuwanie…', () => this.api(`browse/${this.type}/${r.id}`, undefined, 'DELETE'), [], 150);
        this.current = null;
        box.remove();
        await this.refresh();
        this.flash('Usunięto.');
        this.onChanged(this.type);
      } catch (e) { box.remove(); this.renderForm(r.values, r.readOnly); this.showError(e.message); }
    });
    box.append(yes, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    yes.focus();
  }

  recordName(r) {
    const v = r.values;
    return [v.TITLE, v.LAST_NAME, v.FIRST_NAME, v.ABBREVIATION, v.NAME, v.CAPTION].filter(Boolean).join(' ') || `#${r.id}`;
  }

  // potwierdzenie typowej siatki - usuwa wszystkie dotychczasowe godziny
  askPreset(p) {
    this.formWrap.querySelectorAll('.b-confirm').forEach(b => b.remove());
    const box = el('div', 'b-confirm');
    box.append(el('p', '', `Utworzyć siatkę „${p.label}”? Wszystkie dotychczasowe godziny siatki zostaną usunięte.`));
    const yes = button('Utwórz siatkę', 'primary danger', async () => {
      yes.disabled = true;
      try {
        const r = await withProgress(this.listWrap, 'Tworzenie siatki…', () => this.api(`browse/${this.type}/generate`, { preset: p.code }), [], 150);
        box.remove();
        await this.refresh();
        this.count.textContent = `Utworzono godzin: ${r.count}`;
        this.onChanged(this.type);
      } catch (e) { box.querySelector('p').textContent = e.message; yes.disabled = false; }
    });
    box.append(yes, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    yes.focus();
  }

  // --- hierarchia: zasoby nadrzędne i podrzędne -------------------------------------------------
  async renderHierarchy(w, readOnly) {
    const box = el('section', 'b-hier');
    const head = el('div', 'b-hier-head');
    head.append(el('h3', '', 'Zależności'));
    const kind = this.select(this.meta.hierarchy.map(k => ({ code: k.code, name: k.name })), this.hierKind || 'STREAM');
    kind.firstChild.remove();   // bez pustej pozycji
    kind.value = this.hierKind || 'STREAM';
    kind.title = 'Rodzaj hierarchii';
    kind.hidden = true;   // 2026-12: rodzaj hierarchii ukryty (jak Panel5 w Delphi) - zawsze bieżący rodzaj (domyślnie Potok)
    kind.addEventListener('change', () => { this.hierKind = kind.value; load(); });
    head.append(kind);
    const lists = el('div', 'b-hier-lists');
    box.append(head, lists);
    w.append(box);
    const id = this.current.id;
    const load = async () => {
      let h;
      try { h = await this.api(`browse/${this.type}/${id}/hierarchy?kind=${kind.value}`); } catch (e) { lists.textContent = e.message; return; }
      if (!this.current || this.current.id !== id) return;
      lists.innerHTML = '';
      lists.append(this.hierList('Nadrzędne', h.parents, true, readOnly, load), this.hierList('Podrzędne', h.details, false, readOnly, load));
    };
    load();
  }

  hierList(caption, items, parent, readOnly, reload) {
    const box = el('div', 'b-hier-list');
    const head = el('div', 'b-hier-head');
    head.append(el('b', '', caption), el('span', 'spacer'));
    if (!readOnly) head.append(button(parent ? 'Dodaj nadrzędny' : 'Dodaj podrzędny', 'secondary small', () => this.pickRelated(parent, reload)));
    box.append(head);
    if (!items.length) box.append(el('p', 'muted', 'Brak.'));
    for (const i of items) {
      const row = el('div', 'b-hier-row');
      row.style.paddingLeft = (i.level - 1) * 14 + 'px';
      row.append(el('span', '', i.name || '?'));
      if (i.exclusive) row.append(el('span', 'muted', ' (jeden rodzic)'));
      row.append(el('span', 'spacer'));
      if (!readOnly && i.level === 1) {
        row.append(button('Usuń', 'link', async () => {
          try { await this.api(`browse/${this.type}/${this.current.id}/hierarchy/${i.id}`, undefined, 'DELETE'); reload(); }
          catch (e) { this.showError(e.message); }
        }));
      }
      box.append(row);
    }
    return box;
  }

  // wybór rekordów tego samego słownika do powiązania (jak LookupWindow z wielokrotnym wyborem)
  pickRelated(parent, reload) {
    const box = el('div', 'b-confirm b-pick');
    // 2026-12: the old parent / child mechanism is obsolete - exclusions instead (UUtilities.warnObsoleteHierarchy in Delphi)
    box.append(el('p', 'error', 'Zasoby nadrzędne / podrzędne to PRZESTARZAŁY mechanizm. Zamiast niego używaj Zależności (sekcja "Zależności" powyżej): są szybsze, baza danych gwarantuje brak konfliktów, a zajęcia obiektów zależnych są widoczne w siatce i na wydrukach.'));
    box.append(el('p', '', parent ? 'Wybierz rekordy nadrzędne:' : 'Wybierz rekordy podrzędne:'));
    const q = el('input'); q.type = 'search'; q.placeholder = 'Szukaj…';
    const list = el('div', 'b-pick-list');
    const excl = el('label', 'check'); const ex = el('input'); ex.type = 'checkbox';
    excl.append(ex, ' Jeden rodzic (wyłączny nadrzędny)');
    const chosen = new Set();
    const load = async () => {
      const rows = await this.api(`browse/${this.type}?q=${encodeURIComponent(q.value.trim())}`);
      list.innerHTML = '';
      for (const r of rows.filter(x => x.id !== this.current.id).slice(0, 200)) {
        const l = el('label', 'check'); const c = el('input'); c.type = 'checkbox'; c.checked = chosen.has(r.id);
        c.addEventListener('change', () => (c.checked ? chosen.add(r.id) : chosen.delete(r.id)));
        l.append(c, ' ' + this.recordName(r));
        list.append(l);
      }
    };
    let t; q.addEventListener('input', () => { clearTimeout(t); t = setTimeout(load, 300); });
    const err = el('p', 'error'); err.hidden = true;
    const ok = button('Dodaj', 'primary', async () => {
      try {
        await this.api(`browse/${this.type}/${this.current.id}/hierarchy`, { parent, ids: [...chosen], kind: this.hierKind || 'STREAM', exclusive: ex.checked });
        box.remove(); reload();
      } catch (e) { err.textContent = e.message; err.hidden = false; }
    });
    box.append(q, list, excl, err, ok, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    q.focus();
    load();
  }

  // --- zależności (EXCLUSIONS; wykładowcy, grupy, zasoby): obiekty, które nie mogą mieć zajęć w tym samym czasie (sekcja "Zależności" w Delphi) ---
  async renderExclusions(w, readOnly) {
    const box = el('section', 'b-hier');
    const head = el('div', 'b-hier-head');
    head.append(el('h3', '', 'Zależności'), el('span', 'spacer'));
    head.title = 'Obiekty zależne nie mogą mieć zajęć w tym samym czasie co ten obiekt.';
    const id = this.current.id;
    const list = el('div', 'b-hier-list');
    const load = async () => {
      let items;
      try { items = await this.api(`browse/${this.type}/${id}/exclusions`); } catch (e) { list.textContent = e.message; return; }
      if (!this.current || this.current.id !== id) return;
      list.innerHTML = '';
      if (!items.length) list.append(el('p', 'muted', 'Brak.'));
      for (const i of items) {
        const row = el('div', 'b-hier-row');
        row.append(el('span', '', i.name || '?'), el('span', 'muted', i.print ? ' (drukowana na rozkładzie)' : ' (niedrukowana)'), el('span', 'spacer'));
        if (!readOnly) {
          row.append(button('Usuń', 'link', async () => {
            try { await this.api(`browse/${this.type}/${id}/exclusions/${i.id}`, undefined, 'DELETE'); load(); }
            catch (e) { this.showError(e.message); }
          }));
        }
        list.append(row);
      }
    };
    if (!readOnly) head.append(button('Dodaj zależność', 'secondary small', () => this.pickExclusions(load)));
    box.append(head, list);
    w.append(box);
    load();
  }

  // wybór obiektów zależnych (LookupWindow w UUtilities.exclusionsAdd); "drukuj" - pytanie o pokazywanie na rozkładzie
  pickExclusions(reload) {
    const box = el('div', 'b-confirm b-pick');
    box.append(el('p', '', 'Wybierz obiekty, które nie mogą mieć zajęć w tym samym czasie:'));
    const q = el('input'); q.type = 'search'; q.placeholder = 'Szukaj…';
    const list = el('div', 'b-pick-list');
    const pr = el('label', 'check'); const prc = el('input'); prc.type = 'checkbox';
    pr.append(prc, ' Zależność ma być pokazywana na rozkładzie (siatka, wydruk)');
    const chosen = new Set();
    const load = async () => {
      const rows = await this.api(`browse/${this.type}?q=${encodeURIComponent(q.value.trim())}`);
      list.innerHTML = '';
      for (const r of rows.filter(x => x.id !== this.current.id).slice(0, 200)) {
        const l = el('label', 'check'); const c = el('input'); c.type = 'checkbox'; c.checked = chosen.has(r.id);
        c.addEventListener('change', () => (c.checked ? chosen.add(r.id) : chosen.delete(r.id)));
        l.append(c, ' ' + this.recordName(r));
        list.append(l);
      }
    };
    let t; q.addEventListener('input', () => { clearTimeout(t); t = setTimeout(load, 300); });
    const err = el('p', 'error'); err.hidden = true;
    const send = async confirm => {
      const r = await this.api(`browse/${this.type}/${this.current.id}/exclusions`, { ids: [...chosen], print: prc.checked, confirm });
      if (r.status === 'conflicts') return r;
      box.remove(); reload(); return null;
    };
    const ok = button('Dodaj', 'primary', async () => {
      err.hidden = true;
      try {
        const r = await send(false);
        if (!r) return;
        // obiekty mają już zajęcia w tych samych terminach: istniejące konflikty zostają, nowe nie będą dopuszczone
        const c = el('div', 'b-confirm');
        c.append(el('p', '', 'Istnieją terminy, w których oba obiekty mają zajęcia w tym samym czasie. Rozumiem, że zezwalasz na istniejące konflikty, lecz nie chcesz pozwolić na wystąpienie nowych, tak?'));
        for (const x of r.conflicts) c.append(el('p', 'muted', `${x.name}: ${x.terms.join(', ')}${x.count > x.terms.length ? ` … (razem ${x.count})` : ''}`));
        const yes = button('Tak, dodaj', 'primary', async () => {
          try { await send(true); } catch (e) { c.remove(); err.textContent = e.message; err.hidden = false; }
        });
        c.append(yes, button('Anuluj', 'secondary', () => c.remove()));
        box.prepend(c);
        yes.focus();
      } catch (e) { err.textContent = e.message; err.hidden = false; }
    });
    box.append(q, list, pr, err, ok, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    q.focus();
    load();
  }

  // eksport bieżącej listy (z filtrem i sortowaniem) do Excela - jak dm.ExportToExcel(DBGrid)
  exportExcel() {
    const cols = this.listColumns();
    const rows = this.rows.map(r => cols.map(c => {
      if (c.attr) return c.type === 'N' && r.values[c.name] !== undefined && r.values[c.name] !== null ? Number(r.values[c.name]) : r.values[c.name];
      const f = this.meta.fields.find(x => x.name === c.name);
      return f && f.type === 'lookup' ? (r.display[c.name] ?? r.values[c.name]) : r.values[c.name];
    }));
    downloadXlsx(this.meta.title.toLowerCase(), this.meta.title, cols.map(c => c.label), rows);
  }

  // --- atrybuty (pola definiowane przez użytkownika, FLEX_COL_USAGE) -------------------------------------
  // kontekst listy: zasoby - kategoria wybrana w filtrze (flexSetContextNameInListView), inne okna - DEFAULT
  listContext() {
    if (!this.meta.attrContextByCategory) return 'DEFAULT';
    const v = this.filter && this.filter.value;
    const c = v && (this.lookups.RESCAT || []).find(x => String(x.code) === v);
    return c ? c.name : 'DEFAULT';
  }
  // kontekst rekordu: zasoby - kategoria w formularzu (flexSetContextNameInFormView)
  recordContext() {
    if (!this.meta.attrContextByCategory) return 'DEFAULT';
    const i = this.inputs && this.inputs.RESCAT_ID;
    const v = i ? i.value : this.attrValues && this.attrValues.RESCAT_ID;
    const c = v && (this.lookups.RESCAT || []).find(x => String(x.code) === String(v));
    return c ? c.name : 'DEFAULT';
  }
  listColumns() {
    const ctx = this.listContext();
    const attrs = (this.meta.attributes || []).filter(d => d.context === ctx)
      .map(d => ({ name: d.name, label: d.caption, type: d.type, attr: true }));
    return [...this.meta.columns, ...attrs];
  }

  // pola atrybutów kontekstu rekordu; przy zmianie kategorii wpisane wartości zostają (te same kolumny)
  renderAttributes() {
    const box = this.attrBox;
    if (!box) return;
    const keep = {};
    for (const [n, i] of Object.entries(this.attrInputs || {})) keep[n] = i.value;
    box.innerHTML = '';
    this.attrInputs = {};
    const ctx = this.recordContext();
    this.attrDefs = (this.meta.attributes || []).filter(d => d.context === ctx);
    if (!this.attrDefs.length && !this.design) return;
    const head = el('div', 'b-group b-attr-head');
    head.append(el('span', '', this.meta.attrContextByCategory && ctx !== 'DEFAULT' ? `Atrybuty (${ctx})` : 'Atrybuty'));
    if (this.design) head.append(button('+ Dodaj atrybut', 'link small', () => this.attrEditor(null, ctx), 'Nowe pole w tym oknie' + (ctx !== 'DEFAULT' ? ` (kategoria ${ctx})` : '')));
    box.append(head);
    for (const d of this.attrDefs) {
      const lb = el('label', 'b-field');
      const cap = el('span', '', d.caption + (d.required ? ' *' : ''));
      let input = el('input');
      if (d.type === 'N') { input.type = 'number'; input.step = 'any'; }
      else if (d.type === 'D') input.type = 'date';
      else input.maxLength = 240;
      const v = d.name in keep ? keep[d.name] : (this.attrValues || {})[d.name];
      input.value = v ?? '';
      if (d.type === 'S' && d.width) input.style.maxWidth = `${Math.max(120, Math.min(600, d.width * 1.4))}px`;
      input.disabled = this.attrReadOnly;
      if (d.checkMessage) lb.title = 'Warunek poprawności: ' + d.checkMessage;
      this.attrInputs[d.name] = input;
      if (this.design) {
        const row = el('span', 'b-vis-box');
        row.append(input, button('Zmień', 'link small', () => this.attrEditor(d, ctx), 'Etykieta, wymagalność, wartość domyślna, warunek poprawności'));
        if (!d.system) row.append(button('Usuń', 'link small danger', () => this.attrDelete(d, ctx), 'Usuń atrybut (dane w tej kolumnie zostają, ale pole przestaje być widoczne)'));
        else row.append(el('span', 'muted small-text', 'atrybut systemowy'));
        lb.append(cap, row);
      } else lb.append(cap, input);
      box.append(lb);
    }
  }

  // nowy rekord: wartości domyślne atrybutów (flexDefaultValues - zapytania wpisane przy definicji atrybutu)
  async fillAttrDefaults() {
    if (!(this.attrDefs || []).some(d => d.hasDefault)) return;
    try {
      const v = await this.api(`browse/${this.type}/attributes/defaults?context=${encodeURIComponent(this.recordContext())}`);
      for (const [n, x] of Object.entries(v)) if (this.attrInputs[n] && !this.attrInputs[n].value) this.attrInputs[n].value = x ?? '';
    } catch { /* bez wartości domyślnych */ }
  }

  toggleDesign() {
    this.design = !this.design;
    this.bDesign.setAttribute('aria-pressed', String(this.design));
    this.bDesign.classList.toggle('active', this.design);
    this.renderAttributes();
  }

  async reloadMeta() {
    this.meta = await this.api(`browse/${this.type}/meta`);
    this.renderList();
    this.renderAttributes();
  }

  // dodanie / zmiana atrybutu (FFlexNewAttribute, "Zaawansowana konfiguracja atrybutów")
  attrEditor(d, ctx) {
    this.formWrap.querySelectorAll('.b-confirm').forEach(b => b.remove());
    const box = el('div', 'b-confirm b-pick b-attr-edit');
    box.append(el('p', '', d ? `Atrybut „${d.caption}”${ctx !== 'DEFAULT' ? ` (kategoria ${ctx})` : ''}` : `Nowy atrybut${ctx !== 'DEFAULT' ? ` (kategoria ${ctx})` : ''}`));
    const field = (label, ctrl, hint) => { const l = el('label', 'b-field'); l.append(el('span', '', label), ctrl); if (hint) l.title = hint; box.append(l); return ctrl; };
    const type = el('select');
    for (const [k, v] of [['S', 'Tekst'], ['N', 'Liczba'], ['D', 'Data']]) type.append(new Option(v, k));
    type.value = d ? d.type : 'S';
    type.disabled = !!d;
    field('Typ pola', type);
    const caption = field('Etykieta', Object.assign(el('input'), { value: d ? d.caption : '', maxLength: 240 }));
    const width = field('Szerokość pola (w punktach)', Object.assign(el('input'), { type: 'number', value: d ? d.width || 100 : 100, min: 20, max: 1000 }));
    const reqL = el('label', 'check'); const req = el('input'); req.type = 'checkbox'; req.checked = !!(d && d.required);
    reqL.append(req, ' Wymagane'); reqL.title = 'Czy podanie wartości w tym polu będzie wymagane?'; box.append(reqL);
    const def = field('Wartość domyślna', el('input'), '');
    const defHint = el('p', 'muted small-text', '');
    box.append(defHint);
    if (d && d.defaultSql) def.placeholder = `obecnie: ${d.defaultSql}`;
    const chk = el('select');
    const chkSql = el('input'); chkSql.placeholder = "np. select case when :current > 0 then null else 'ERROR' end from dual";
    const chkMsg = el('input'); chkMsg.maxLength = 240;
    const chkRow = el('div', 'b-attr-check');
    const fillChecks = () => {
      chk.innerHTML = '';
      chk.append(new Option(d ? '(bez zmian)' : '(brak)', ''), new Option('(brak warunku)', '-'));
      for (const p of (this.meta.checkPresets || []).filter(p => p.type === type.value)) chk.append(new Option(p.label, String(p.id)));
      chk.append(new Option('Własna formuła…', 'custom'));
      defHint.textContent = { S: 'Przykłady: ABCD, Główny', N: 'Dobrze: 3.1415926, 15922,22   Źle: 15 922,22', D: 'Dobrze: 2010.02.20, Dzisiaj, Dzisiaj - 1   Źle: 02.20.2010, Wczoraj' }[type.value];
      width.parentElement.hidden = type.value === 'D';
    };
    type.addEventListener('change', fillChecks); fillChecks();
    const chkLabel = field('Poprawność pola', chk, 'Warunek sprawdzany przy zapisie rekordu');
    if (d && d.checkMessage) chkLabel.parentElement.title = `Obecnie: ${d.checkMessage}${d.checkSql ? ` (${d.checkSql})` : ''}`;
    const sqlL = field('Formuła (zapytanie SELECT, :current = wartość pola, wynik ERROR = błąd)', chkSql); sqlL.parentElement.hidden = true;
    const msgL = field('Komunikat o błędzie', chkMsg); msgL.parentElement.hidden = true;
    if (d && d.checkMessage) chkMsg.value = d.checkMessage;
    chk.addEventListener('change', () => { sqlL.parentElement.hidden = chk.value !== 'custom'; msgL.parentElement.hidden = chk.value === '' || chk.value === '-'; });
    box.append(chkRow);
    const err = el('p', 'error', ''); err.hidden = true;
    const ok = button(d ? 'Zapisz atrybut' : 'Dodaj atrybut', 'primary', async () => {
      const body = { context: ctx, caption: caption.value, width: Number(width.value), required: req.checked };
      if (!d) body.type = type.value;
      if (def.value.trim() || !d) body.default = def.value;
      if (chk.value === '-') { body.checkSql = ''; }
      else if (chk.value === 'custom') { body.checkSql = chkSql.value; body.checkMessage = chkMsg.value; }
      else if (chk.value !== '') { body.checkPreset = chk.value; body.checkMessage = chkMsg.value; }
      else if (d && chkMsg.value) body.checkMessage = chkMsg.value;
      try {
        if (d) await this.api(`browse/${this.type}/attributes/${d.name}`, body, 'PUT');
        else await this.api(`browse/${this.type}/attributes`, body);
        box.remove();
        await this.reloadMeta();
        this.flash(d ? 'Zapisano atrybut.' : 'Dodano atrybut.');
      } catch (e) { err.textContent = e.message; err.hidden = false; }
    });
    box.append(err, ok, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    caption.focus();
  }

  attrDelete(d, ctx) {
    this.formWrap.querySelectorAll('.b-confirm').forEach(b => b.remove());
    const box = el('div', 'b-confirm');
    box.append(el('p', '', `Czy na pewno chcesz usunąć atrybut „${d.caption}”?`));
    const yes = button('Usuń atrybut', 'primary danger', async () => {
      try {
        await this.api(`browse/${this.type}/attributes/${d.name}?context=${encodeURIComponent(ctx)}`, undefined, 'DELETE');
        box.remove();
        await this.reloadMeta();
        this.flash('Usunięto atrybut.');
      } catch (e) { box.querySelector('p').textContent = e.message; }
    });
    box.append(yes, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    yes.focus();
  }

  // --- zaznaczanie wielu rekordów (Grid.SelectedRows) --------------------------------------------------
  toggleSelected(r) {
    if (!this.selected.size && this.current) this.selected.add(this.current.id);
    if (this.selected.has(r.id)) this.selected.delete(r.id); else this.selected.add(r.id);
    this.anchor = r.id;
    this.bDelete.disabled = !this.meta.canDelete || (!this.selected.size && !this.current);
  }
  selectRange(r) {
    const ids = this.rows.map(x => x.id);
    const a = ids.indexOf(this.anchor ?? (this.current && this.current.id)), b = ids.indexOf(r.id);
    if (a < 0) { this.toggleSelected(r); return; }
    this.selected = new Set(ids.slice(Math.min(a, b), Math.max(a, b) + 1));
    this.bDelete.disabled = !this.meta.canDelete;
  }
  markSelected() {
    this.listWrap.querySelectorAll('tr.sel').forEach(r => r.classList.remove('sel'));
    for (const id of this.selected) { const row = this.listWrap.querySelector(`tr[data-id="${id}"]`); if (row) row.classList.add('sel'); }
    const n = this.selected.size;
    if (this.count) this.count.textContent = `${this.rows.length}${this.rows.length === 2000 ? ' (pierwsze 2000)' : ''}${n > 1 ? ` · zaznaczono: ${n}` : ''}`;
  }
  selectedIds() { return this.selected.size ? [...this.selected] : this.current ? [this.current.id] : []; }

  askDeleteMany() {
    const ids = this.selectedIds();
    const box = el('div', 'b-confirm');
    box.append(el('p', '', `Czy na pewno chcesz usunąć zaznaczone rekordy (${ids.length})?`));
    const yes = button('Usuń', 'primary danger', async () => {
      try {
        const r = await withProgress(this.listWrap, 'Usuwanie…', () => this.api(`browse/${this.type}/delete`, { ids }), [], 150);
        box.remove();
        this.selected.clear();
        this.current = null;
        await this.refresh();
        this.flash(`Usunięto: ${r.deleted}.`);
        if (r.errors.length) this.showError(`Nie usunięto ${r.errors.length}:\n` + r.errors.slice(0, 10).map(x => `#${x.id}: ${x.error}`).join('\n'));
        this.onChanged(this.type);
      } catch (e) { box.querySelector('p').textContent = e.message; }
    });
    box.append(yes, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    yes.focus();
  }

  // "Edytuj zestaw" (FMassUpdateSUB): czy wysyłać e-mail o zmianach w rozkładach - dla zaznaczonych rekordów
  massNotifications() {
    this.formWrap.querySelectorAll('.b-confirm').forEach(b => b.remove());
    const ids = this.selectedIds();
    const box = el('div', 'b-confirm');
    box.append(el('p', '', `Zaznaczonych rekordów: ${ids.length}. Email o zmianach w rozkładach zajęć:`));
    if (ids.length < 2) box.append(el('p', 'muted', 'Zaznacz co najmniej dwa rekordy na liście (Ctrl+kliknięcie lub Shift+kliknięcie).'));
    const run = async v => {
      try {
        const r = await this.api(`browse/${this.type}/notifications`, { ids, value: v });
        box.remove();
        await this.refresh();
        this.flash(v === '+' ? `Zrobione. Emaile będą wysyłane (${r.count}).` : `Zrobione. Emaile NIE będą wysyłane (${r.count}).`);
        if (r.skipped) this.showError(`Pominięto rekordy tylko do odczytu: ${r.skipped}.`);
      } catch (e) { box.querySelector('p').textContent = e.message; }
    };
    const yes = button('Wysyłaj emaile', 'primary', () => run('+'));
    const no = button('Nie wysyłaj', 'secondary', () => run('-'));
    yes.disabled = no.disabled = ids.length < 2;
    box.append(yes, no, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
  }

  // --- "Dostęp": współdzielenie rekordu (TFSharing) ------------------------------------------------------
  // inserting - po dodaniu rekordu (tryb 'I': domyślnie wszyscy z listy mają edycję; bez Anuluj);
  // auto - otwarte automatycznie po dodaniu: tylko gdy jest komu udostępnić
  async openSharing(r, inserting, auto) {
    let data;
    try { data = await this.api(`browse/${this.type}/${r.id}/sharing`); } catch (e) { if (!auto) this.showError(e.message); return; }
    if (auto && data.planners.length <= 1) return;
    if (!data.canEdit && auto) return;
    const access = new Map(data.planners.map(p => [p.id, inserting ? 'E' : p.access]));
    const mine = access.has(data.me) ? data.me : null;
    if (mine && !access.get(mine)) access.set(mine, 'E');
    const d = el('dialog', 'vis-dialog sharing');
    const head = el('div', 'b-head');
    head.append(el('h2', '', `Współdzielenie dla: ${this.recordName(r)}`), el('span', 'spacer'));
    if (!inserting) head.append(button('×', 'link close', () => d.close()));
    const filter = el('input'); filter.type = 'search'; filter.placeholder = 'Szukaj';
    const legend = el('p', 'muted small-text', 'Kliknij, aby zmienić: E - edycja, R - tylko odczyt, puste - brak dostępu.');
    const warn = el('p', 'error', 'Uwaga: odbierasz dostęp sobie - po zapisaniu nie zobaczysz tego rekordu.'); warn.hidden = true;
    const list = el('div', 'vis-list');
    const draw = () => {
      list.innerHTML = '';
      const f = filter.value.trim().toLowerCase();
      for (const p of data.planners) {
        if (f && !p.name.toLowerCase().includes(f)) continue;
        const a = access.get(p.id);
        const row = el('button', 'sharing-row' + (a ? ' on' : ''));
        row.type = 'button';
        row.disabled = !data.canEdit;
        row.append(el('span', 'acc acc-' + (a || 'none'), a || ''), ' ' + p.name);
        row.addEventListener('click', () => {
          const n = a === '' ? 'E' : a === 'E' ? 'R' : '';
          access.set(p.id, n);
          warn.hidden = !(p.id === data.me && n === '');
          draw();
        });
        list.append(row);
      }
    };
    filter.addEventListener('input', draw);
    const tools = el('div', 'vis-tools');
    const setAll = fn => { for (const p of data.planners) access.set(p.id, fn(p)); draw(); };
    if (data.canEdit) {
      tools.append(
        button('Wszyscy', 'link', () => setAll(() => 'E'), 'Edycja dla wszystkich z listy'),
        button('Nikt poza mną', 'link', () => setAll(p => (p.id === data.user || p.id === data.me ? 'E' : '')), 'Tylko ja (i bieżąca autoryzacja)'),
        button('Ja i moje autoryzacje', 'link', () => setAll(p => (p.id === data.user || data.roles.includes(p.id) ? (access.get(p.id) || 'E') : '')), 'Ja i autoryzacje, do których należę'));
    }
    const err = el('p', 'error', data.canEdit ? '' : data.reason); err.hidden = data.canEdit;
    const actions = el('div', 'b-actions vis-actions');
    const ok = button('OK', 'primary', async () => {
      if (!data.canEdit) { d.close(); return; }
      try {
        await this.api(`browse/${this.type}/${r.id}/sharing`, { access: Object.fromEntries(access) }, 'PUT');
        d.close();
        if (!inserting) this.flash('Zapisano dostęp.');
        this.onChanged(this.type);
      } catch (e) { err.textContent = e.message; err.hidden = false; }
    });
    actions.append(ok);
    if (!inserting) actions.append(button('Anuluj', 'secondary', () => d.close()));
    d.append(head, tools, filter, legend, list, warn, err, actions);
    d.addEventListener('close', () => d.remove());
    d.addEventListener('cancel', e => { if (inserting) e.preventDefault(); });
    document.body.append(d);
    draw();
    d.showModal();
    ok.focus();
  }

  // --- "Pobierz z Excel" (TFMassImport) -----------------------------------------------------------------
  importExcel() {
    const m = this.meta;
    const d = el('dialog', 'vis-dialog import');
    const head = el('div', 'b-head');
    head.append(el('h2', '', `Pobieranie danych z programu Excel: ${m.title}`), el('span', 'spacer'), button('×', 'link close', () => d.close()));
    const body = el('div', 'import-body');
    body.append(
      el('p', '', '1. Pobierz szablon i wypełnij go. Pierwszy wiersz to nagłówek - nie zmieniaj go. Rekord jest rozpoznawany po kolumnie „Integration Id” (gdy pusta - po skrócie / nazwie): istniejący jest aktualizowany, nowy - dodawany. Wiersz z samym „Integration Id” usuwa rekord.'),
      el('p', 'muted small-text', 'Kolumny: ' + m.importHeader.join(', ')));
    body.append(button('Pobierz szablon', 'secondary', () => downloadXlsx(`szablon_${m.title.toLowerCase().split(' ')[0]}`, m.title, m.importHeader, [])));
    body.append(el('p', '', '2. Wybierz wypełniony plik (.xlsx):'));
    const file = el('input'); file.type = 'file'; file.accept = '.xlsx,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    body.append(file);
    const out = el('p', 'b-import-result', ''); out.hidden = true;
    const err = el('p', 'error', ''); err.hidden = true;
    const run = async test => {
      err.hidden = true; out.hidden = true;
      if (!file.files[0]) { err.textContent = 'Wybierz plik Excel.'; err.hidden = false; return; }
      let rows;
      try { rows = await readXlsx(file.files[0]); } catch (e) { err.textContent = e.message; err.hidden = false; return; }
      try {
        const r = await withProgress(body, test ? 'Sprawdzanie pliku…' : 'Import danych z pliku Excel…',
          () => this.api(`browse/${this.type}/import`, { header: rows[0] || [], rows: rows.slice(1), test }), [], 150);
        out.textContent = test
          ? `Rekordy są prawidłowe, dane nie zostały zapisane w bazie danych (uruchomienie testowe). Liczba rekordów: ${r.count}`
          : `Rekordy zostały pomyślnie zapisane. Liczba zapisanych rekordów: ${r.count}`;
        out.hidden = false;
        if (!test) { await this.refresh(); this.onChanged(this.type); }
      } catch (e) { err.textContent = e.message; err.hidden = false; }
    };
    const actions = el('div', 'b-actions vis-actions');
    actions.append(button('Chcę tylko przetestować plik', 'secondary', () => run(true)), button('Chcę zaimportować plik', 'primary', () => run(false)),
      button('Zamknij', 'secondary', () => d.close()));
    d.append(head, body, out, err, actions);
    d.addEventListener('close', () => d.remove());
    document.body.append(d);
    d.showModal();
  }

  // --- "Utwórz tygodnie" okresu ---------------------------------------------------------------------------
  askWeeks(r) {
    this.formWrap.querySelectorAll('.b-confirm').forEach(b => b.remove());
    const box = el('div', 'b-confirm');
    box.append(el('p', '', 'Czy utworzyć tygodniowe okresy dla bieżącego okresu? Jeżeli tygodnie tego okresu już istnieją, zostaną usunięte i utworzone od nowa.'));
    const yes = button('Utwórz tygodnie', 'primary', async () => {
      yes.disabled = true;
      try {
        const x = await withProgress(this.formWrap, 'Tworzenie tygodni…', () => this.api(`browse/${this.type}/${r.id}/weeks`, {}), [], 150);
        box.remove();
        this.flash(`Zrobione. Tygodni: ${x.count}.`);
        if (this.toggle && this.toggle.checked) await this.refresh(r.id);
        this.onChanged(this.type);
      } catch (e) { box.querySelector('p').textContent = e.message; yes.disabled = false; }
    });
    box.append(yes, button('Anuluj', 'secondary', () => box.remove()));
    this.formWrap.prepend(box);
    yes.focus();
  }

  // --- "Tematy zajęć" przedmiotu (USubTopics.SubTopicsEdit) -------------------------------------------------
  async openTopics(r, readOnly) {
    let data;
    try { data = await this.api(`browse/${this.type}/${r.id}/topics`); } catch (e) { this.showError(e.message); return; }
    const d = el('dialog', 'vis-dialog topics');
    const head = el('div', 'b-head');
    head.append(el('h2', '', 'Tematy zajęć'), el('span', 'spacer'));
    const sub = el('p', 'topics-sub', `Przedmiot: ${data.subject}`);
    const formSel = el('select');
    const hint = el('p', 'muted small-text', 'Jeden temat w linii, w kolejności spotkań - numer z lewej to numer spotkania. Spotkanie to zajęcia grupy z przedmiotu i formy w kolejnych kratkach jednego dnia (np. kratki 1-2). Temat na dwa spotkania wpisz w dwóch liniach. Puste linie są pomijane. Lista „(wszystkie formy)” jest używana dla form bez własnej listy. Listę można wkleić z sylabusa (Ctrl+V).');
    const wrap = el('div', 'topics-edit');
    const gutter = el('pre', 'topics-gutter');
    const text = el('textarea', 'topics-text'); text.wrap = 'off'; text.spellcheck = false; text.readOnly = !!readOnly;
    wrap.append(gutter, text);
    const status = el('span', 'muted');
    const err = el('p', 'error', ''); err.hidden = true;
    let modified = false, cur = data.form;
    const numbers = () => {
      let no = 0;
      gutter.textContent = text.value.split('\n').map(l => (l.trim() ? String(++no) : '')).join('\n') + '\n';
      gutter.scrollTop = text.scrollTop;
      status.textContent = `Tematów (spotkań): ${no}${modified ? '   - zmiany niezapisane' : ''}`;
    };
    const fillForms = () => {
      formSel.innerHTML = '';
      for (const f of data.forms) formSel.append(new Option(f.count ? `${f.name}   (tematów: ${f.count})` : f.name, f.id));
      formSel.value = cur;
    };
    const load = async form => {
      data = await this.api(`browse/${this.type}/${r.id}/topics?form=${encodeURIComponent(form)}`);
      cur = data.form; fillForms();
      text.value = data.topics.join('\n'); modified = false; numbers();
    };
    const save = async () => {
      err.hidden = true;
      try {
        const x = await this.api(`browse/${this.type}/${r.id}/topics`, { form: cur, topics: text.value.split('\n') }, 'PUT');
        modified = false;
        await load(cur);
        status.textContent = `Zapisano tematy: ${x.count}.`;
        return true;
      } catch (e) { err.textContent = e.message; err.hidden = false; return false; }
    };
    // zmiana formy / zamknięcie przy niezapisanych zmianach: Tak - zapisz, Nie - porzuć, Anuluj - zostań
    const askSave = () => new Promise(resolve => {
      if (!modified) return resolve(true);
      const box = el('div', 'b-confirm');
      box.append(el('p', '', `Zapisać zmiany w tematach (${(data.forms.find(f => f.id === cur) || {}).name || ''})?`));
      const done = v => { box.remove(); resolve(v); };
      box.append(button('Tak', 'primary', async () => done(await save())), button('Nie', 'secondary', () => { modified = false; done(true); }), button('Anuluj', 'secondary', () => done(false)));
      d.insertBefore(box, wrap);
    });
    formSel.addEventListener('change', async () => {
      const want = formSel.value;
      formSel.value = cur;
      if (await askSave()) await load(want);
    });
    text.addEventListener('input', () => { modified = true; numbers(); });
    text.addEventListener('scroll', () => { gutter.scrollTop = text.scrollTop; });
    const row = el('label', 'b-field'); row.append(el('span', '', 'Forma zajęć'), formSel);
    const actions = el('div', 'b-actions vis-actions');
    const bSave = button('Zapisz', 'primary', save); bSave.disabled = !!readOnly;
    const close = async () => { if (await askSave()) d.close(); };
    actions.append(status, el('span', 'spacer'), bSave, button('Zamknij', 'secondary', close));
    head.append(button('×', 'link close', close));
    d.append(head, sub, row, hint, wrap, err, actions);
    d.addEventListener('cancel', e => { e.preventDefault(); close(); });
    d.addEventListener('close', () => d.remove());
    document.body.append(d);
    fillForms();
    text.value = data.topics.join('\n');
    numbers();
    d.showModal();
    text.focus();
  }
}
