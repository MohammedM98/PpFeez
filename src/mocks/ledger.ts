// The Excel ledger (docs/PLAN-excel-ledger.md) in the browser: two registered workbooks kept in memory,
// with the same reading, numbering, sending, editing and deleting rules as the core. The money here
// simulates the core's own formulas; UI code never does this.
import type {
  AppError, ErrorCode, LedgerFile, LedgerFileView, LedgerKind, LedgerMatch, LedgerRow, LedgerRowInput, LedgerRowRef,
  LedgerSendPreview, LedgerSheet, LedgerStats, LedgerStatus,
} from '@/lib/contract';
import type { Db, TxnRow } from './db';

type SRow = {
  seq: number | null; date: string | null; dateText: string | null; name: string | null;
  kind: LedgerKind; status: LedgerStatus | null; match: LedgerMatch | null;
  full: number | null; value: number | null; rateBps: number | null; commissionFixed: number | null;
  notes: string | null; description: string | null; paypalTxnId: string | null; payerEmail: string | null;
  method: string | null; network: string | null; payoutRef: string | null; wallet: string | null;
};
type SSheet = { name: string; currency: string; valueCurrency: string; capacity: number; rows: SRow[] };
type SFile = {
  id: number; path: string; label: string; customerId: number | null; isDefault: boolean; exists: boolean;
  layout: 'legacy' | 'v2'; commissionBps: number; updatedAt: string | null; sheets: SSheet[];
};

/** first data row of a sheet (title rows 1–2, headings in row 3) */
const FIRST_ROW = 4;
const USD_SHEET = 'PayPal Transfers';
const ILS_SHEET = 'حوالات شيكل ₪';
const EUR_SHEET = 'حوالات يورو €';
const SHEET_OF: Record<string, string> = { USD: USD_SHEET, ILS: ILS_SHEET, EUR: EUR_SHEET };

let files: SFile[] = [];
let nextId = 100;
/** `?ledgerFault=` or window.__ppfeezMock.setLedgerFault(): the file open in Excel, a renamed heading… */
export type LedgerFault = 'locked' | 'layout' | 'full' | 'changed' | 'missing' | null;
let fault: LedgerFault = null;
export const setLedgerFault = (f: LedgerFault) => {
  fault = f;
  const mine = files.find((x) => x.isDefault);
  if (mine) mine.exists = f !== 'missing';
};

const fail = (code: ErrorCode, messageAr: string, field?: string): never => {
  const e: AppError = { code, messageAr, ...(field ? { field } : {}) };
  throw e;
};
const nowIso = () => new Date().toISOString();
const dayStr = (daysAgo: number) => {
  const d = new Date(Date.now() - daysAgo * 86_400_000);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
};
const blank = (): SRow => ({
  seq: null, date: null, dateText: null, name: null, kind: 'transfer', status: null, match: null, full: null, value: null, rateBps: null,
  commissionFixed: null, notes: null, description: null, paypalTxnId: null, payerEmail: null, method: null, network: null, payoutRef: null, wallet: null,
});
const transfer = (seq: number, ago: number, name: string, full: number, value: number, pp: string, extra: Partial<SRow> = {}): SRow => ({
  ...blank(), seq, date: dayStr(ago), name, kind: 'transfer', status: 'completed', match: 'matched', full, value,
  description: "You've got money", paypalTxnId: pp, payerEmail: `${name.split(' ')[0].toLowerCase()}@example.com`, ...extra,
});
const payout = (seq: number, ago: number, value: number, ref: string, extra: Partial<SRow> = {}): SRow => ({
  ...blank(), seq, date: dayStr(ago), name: 'payment', kind: 'payout', value, method: 'USDT', network: 'TRC20', payoutRef: ref, ...extra,
});

const NAMES = ['Olivia Turner', 'Noah Bennett', 'Ava Morales', 'Liam Foster', 'Isabella Reed', 'Mason Hughes', 'Sophia Price',
  'Ethan Ward', 'Mia Coleman', 'Lucas Perry', 'Amelia Ross', 'James Powell', 'Harper Long', 'Benjamin Hayes', 'Evelyn Kim'];

function seedFiles(db: Db): SFile[] {
  // «ملفي»: the owner's workbook in the old layout, about a third full, with a few payouts and one sent row
  const usd: SRow[] = [];
  let seq = 0;
  for (let i = 0; i < 26; i++) {
    seq++;
    const ago = 12 - Math.floor(i / 2.4);
    if (i === 7 || i === 15 || i === 22) { usd.push(payout(seq, ago, [150000, 90000, 120000][i % 3], `PO-${3300 + i}`)); continue; }
    if (i === 19) { usd.push({ ...blank(), seq, date: dayStr(ago), name: 'Jacob Miller', kind: 'sent', value: 25000, notes: 'دُفعت من حساب PayPal الآخر' }); continue; }
    const full = 4000 + ((i * 7919) % 46000);
    const fee = Math.round(full * 0.044) + 30;
    const extra: Partial<SRow> = {};
    if (i === 3) extra.status = 'pending';
    if (i === 11) extra.status = 'refunded';
    if (i === 13) extra.match = 'unmatched';
    if (i === 24) extra.match = 'unreviewed';
    if (i === 9) extra.dateText = '12/11/2026 مساءً';
    const row = transfer(seq, ago, NAMES[i % NAMES.length], full, full - fee, `9LG${String(40210 + i * 37)}AA${String(1000 + i)}`, extra);
    if (i === 9) row.date = null;
    usd.push(row);
  }
  // one of the inbox transactions is already in the file (its badge, and a duplicate when sent again)
  const emily = db.txns.find((t) => t.id === 1);
  if (emily) {
    seq++;
    usd.push(transfer(seq, 0, emily.payerName ?? '', emily.grossMinor, emily.netMinor ?? emily.grossMinor, emily.paypalTxnId, { match: 'unreviewed' }));
  }
  const ils: SRow[] = [
    { ...transfer(1, 6, 'Yossi Levi', 120000, 32400, '4LK20931PQ5512091'), description: 'עבור עיצוב לוגו' },
    { ...transfer(2, 2, 'Dana Cohen', 45000, 0, '4LK20931PQ5512777'), value: null, notes: 'الأصلي 465.00 ILS' },
  ];
  const mine: SFile = {
    id: 1, path: 'D:\\PayPal\\December-Paypal12.xlsx', label: 'December-Paypal12', customerId: null, isDefault: true, exists: true,
    layout: 'legacy', commissionBps: 300, updatedAt: new Date(Date.now() - 86_400_000).toISOString(),
    sheets: [
      { name: USD_SHEET, currency: 'USD', valueCurrency: 'USD', capacity: 399, rows: usd },
      { name: ILS_SHEET, currency: 'ILS', valueCurrency: 'USD', capacity: 399, rows: ils },
      { name: EUR_SHEET, currency: 'EUR', valueCurrency: 'USD', capacity: 399, rows: [] },
    ],
  };
  // a customer's own ledger in the new layout, started with a carried balance
  const hisham: SFile = {
    id: 2, path: 'D:\\العملاء\\دفتر هشام الزعبي.xlsx', label: 'دفتر هشام الزعبي', customerId: 8, isDefault: false, exists: true,
    layout: 'v2', commissionBps: 2000, updatedAt: new Date(Date.now() - 3 * 86_400_000).toISOString(),
    sheets: [
      { name: USD_SHEET, currency: 'USD', valueCurrency: 'USD', capacity: 2000, rows: [
        { ...blank(), seq: 1, date: dayStr(20), name: 'رصيد مُرحّل', kind: 'carried', value: 41250, notes: 'من ملف نوفمبر' },
        transfer(2, 14, 'Chloe Price', 9000, 8577, '2HZ70001AB0000001'),
        transfer(3, 11, 'Ethan Brooks', 21500, 20836, '2HZ70001AB0000002'),
        transfer(4, 8, 'Ava Collins', 15000, 14535, '2HZ70001AB0000003', { rateBps: 1500 }),
        payout(5, 5, 30000, 'TX-88213', { wallet: 'TQ5kz…9mRw' }),
      ] },
      { name: ILS_SHEET, currency: 'ILS', valueCurrency: 'USD', capacity: 2000, rows: [] },
      { name: EUR_SHEET, currency: 'EUR', valueCurrency: 'USD', capacity: 2000, rows: [] },
    ],
  };
  return [mine, hisham];
}

export function resetLedger(db: Db, opts: { none?: boolean; fault?: LedgerFault } = {}) {
  files = opts.none ? [] : seedFiles(db);
  nextId = 100;
  fault = null;
  if (opts.fault) setLedgerFault(opts.fault);
}

// ---------------------------------------------------------------- reading
const halfAway = (x: number) => Math.sign(x) * Math.round(Math.abs(x));

/** commission, net and running balance, the way the workbook's formulas work them out */
function computeRows(f: SFile, sh: SSheet): LedgerRow[] {
  let bal = 0;
  return sh.rows.map((r, i) => {
    let commission: number | null = null;
    let net: number | null = null;
    if (r.value !== null) {
      if (r.kind === 'transfer') {
        const signed = r.status === 'refunded' ? -Math.abs(r.value) : r.value;
        commission = r.commissionFixed ?? halfAway((signed * (r.rateBps ?? f.commissionBps)) / 10_000);
        net = signed - commission;
      } else if (r.kind === 'payout' || r.kind === 'sent') { commission = 0; net = -Math.abs(r.value); }
      else { commission = 0; net = r.value; }
    }
    const counts = r.kind !== 'transfer' || r.status === 'completed' || r.status === 'refunded';
    if (counts && net !== null) bal += net;
    const ref: LedgerRowRef = { sheet: sh.name, row: FIRST_ROW + i, fingerprint: fingerprint(r) };
    return {
      ...ref, seq: r.seq, date: r.date, dateText: r.date ? null : r.dateText, name: r.name, kind: r.kind, status: r.kind === 'transfer' ? r.status : null,
      match: r.match, fullMinor: r.full, valueMinor: r.value, commissionBps: f.layout === 'v2' ? r.rateBps : null,
      commissionMinor: commission, netMinor: net, balanceMinor: r.value === null ? null : bal,
      notes: r.notes, description: r.description, paypalTxnId: r.paypalTxnId, payerEmail: r.payerEmail,
      method: r.method, network: r.network, payoutRef: r.payoutRef, wallet: r.wallet,
      txnId: r.paypalTxnId ? (dbRef?.txns.find((t) => t.paypalTxnId === r.paypalTxnId)?.id ?? null) : null,
    };
  });
}

function fingerprint(r: SRow): string {
  const s = `${r.seq}|${r.name}|${r.value}|${r.paypalTxnId}`;
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  return (h >>> 0).toString(36);
}

function statsOf(rows: LedgerRow[]): LedgerStats {
  const s: LedgerStats = {
    currency: 'USD', grossMinor: 0, commissionMinor: 0, netMinor: 0, paidMinor: 0, sentMinor: 0, carriedMinor: 0, remainingMinor: 0,
    transfers: 0, payouts: 0, sent: 0, pending: 0, failed: 0, refunded: 0, unmatched: 0, missingValue: 0,
  };
  for (const r of rows) {
    if (r.match === 'unmatched') s.unmatched++;
    if (r.kind === 'transfer') {
      s.transfers++;
      if (r.status === 'pending') s.pending++;
      if (r.status === 'failed') s.failed++;
      if (r.status === 'refunded') s.refunded++;
      if (r.valueMinor === null) { s.missingValue++; continue; }
      if (r.status !== 'completed' && r.status !== 'refunded') continue;
      s.grossMinor += r.status === 'refunded' ? -Math.abs(r.valueMinor) : r.valueMinor;
      s.commissionMinor += r.commissionMinor ?? 0;
      s.netMinor += r.netMinor ?? 0;
    } else if (r.kind === 'payout') { s.payouts++; s.paidMinor += Math.abs(r.valueMinor ?? 0); }
    else if (r.kind === 'sent') { s.sent++; s.sentMinor += Math.abs(r.valueMinor ?? 0); }
    else s.carriedMinor += r.valueMinor ?? 0;
  }
  s.remainingMinor = s.netMinor - s.paidMinor - s.sentMinor + s.carriedMinor;
  return s;
}

function sumStats(all: LedgerStats[]): LedgerStats {
  const out = statsOf([]);
  for (const s of all) for (const k of Object.keys(out) as (keyof LedgerStats)[]) if (k !== 'currency') (out[k] as number) += s[k] as number;
  return out;
}

let dbRef: Db | null = null;

function fileView(f: SFile): LedgerFile {
  const c = f.customerId !== null ? dbRef?.customers.find((x) => x.id === f.customerId) : null;
  return {
    id: f.id, path: f.path, label: f.label, customer: c ? { id: c.id, name: c.name } : null, isDefault: f.isDefault, exists: f.exists,
    layout: f.exists ? f.layout : null, commissionBps: f.exists ? f.commissionBps : null,
    rowCount: f.sheets.reduce((n, s) => n + s.rows.length, 0), updatedAt: f.updatedAt,
  };
}

function getFile(fileId: number): SFile {
  return files.find((f) => f.id === fileId) ?? fail('not_found', 'الدفتر غير موجود في القائمة');
}

function readable(f: SFile) {
  if (!f.exists) fail('not_found', `الملف غير موجود في مكانه: ${f.path}`);
  if (fault === 'locked' && f.isDefault) fail('file_locked', 'الملف مفتوح في Excel ولا يمكن قراءته الآن. أغلقه ثم أعد المحاولة.');
  if (fault === 'layout' && f.isDefault) fail('excel_layout', 'لم أجد عمود «قيمة التحويل» في ورقة «PayPal Transfers». أعد العنوان كما كان في الصف 3.');
}
function writable(f: SFile) {
  readable(f);
}

function view(f: SFile): LedgerFileView {
  readable(f);
  const sheets: LedgerSheet[] = f.sheets.map((sh) => {
    const rows = computeRows(f, sh);
    return { name: sh.name, currency: sh.currency, valueCurrency: sh.valueCurrency, used: sh.rows.length, capacity: sh.capacity, rows, stats: statsOf(rows) };
  });
  return { file: fileView(f), sheets, total: sumStats(sheets.map((s) => s.stats)) };
}

/** the mirror (ق3): which registered files hold this PayPal id */
export function ledgerFileIdsOf(paypalTxnId: string): number[] {
  return files.filter((f) => f.exists && f.sheets.some((s) => s.rows.some((r) => r.paypalTxnId === paypalTxnId))).map((f) => f.id);
}

// ---------------------------------------------------------------- sending (ق5–ق7, plan §6.4)
function rowFromTxn(f: SFile, t: TxnRow, seq: number): { row: SRow; warnings: string[] } {
  const usd = t.currency === 'USD';
  const warnings: string[] = [];
  if (t.feeMinor === null && t.type === 'payment') warnings.push('سحب إلى بنك/بطاقة — بلا صافٍ');
  if (!usd) warnings.push('أدخل القيمة بالدولار بعد الإرسال');
  if (t.needsReview) warnings.push('تحتاج مراجعة');
  const row: SRow = {
    ...blank(), seq, date: t.occurredAt.slice(0, 10), name: t.payerName || t.payerEmail, kind: 'transfer',
    status: t.type !== 'payment' ? 'refunded' : t.holdStatus ? 'pending' : 'completed',
    match: t.matched ? 'matched' : 'unreviewed',
    full: usd ? Math.abs(t.grossMinor) : Math.abs(t.netMinor ?? t.grossMinor),
    value: usd ? Math.abs(t.netMinor ?? t.grossMinor) : null,
    notes: usd ? t.note : [t.note, `الأصلي ${Math.abs(t.grossMinor) / 100} ${t.currency}`].filter(Boolean).join(' · '),
    description: t.payerNote ?? 'دفعة PayPal', paypalTxnId: t.paypalTxnId, payerEmail: t.payerEmail,
  };
  // v2 and a customer's file: the transfer's own rate when it differs from the file's (plan §5)
  if (f.layout === 'v2' && f.customerId !== null && t.customerId === f.customerId && t.commissionBps !== null && t.commissionBps !== f.commissionBps) row.rateBps = t.commissionBps;
  return { row, warnings };
}

function preview(f: SFile, txnIds: number[]) {
  readable(f);
  const out: LedgerSendPreview & { rows: { sheet: string; row: SRow }[] } = { file: fileView(f), toAdd: [], duplicates: [], notAllowed: [], freeAfter: [], rows: [] };
  const nextSeq = new Map(f.sheets.map((s) => [s.name, Math.max(0, ...s.rows.map((r) => r.seq ?? 0))]));
  const adding = new Map<string, number>();
  for (const id of txnIds) {
    const t = dbRef?.txns.find((x) => x.id === id);
    if (!t) { out.notAllowed.push({ txnId: id, reasonAr: 'المعاملة غير موجودة' }); continue; }
    const dupSheet = f.sheets.find((s) => s.rows.some((r) => r.paypalTxnId === t.paypalTxnId));
    if (dupSheet) {
      out.duplicates.push({ txnId: id, sheet: dupSheet.name, seq: dupSheet.rows.find((r) => r.paypalTxnId === t.paypalTxnId)?.seq ?? null });
      continue;
    }
    const sheet = f.sheets.find((s) => s.name === SHEET_OF[t.currency]);
    if (!sheet) { out.notAllowed.push({ txnId: id, reasonAr: `لا ورقة لعملة ${t.currency} في هذا الملف` }); continue; }
    if (sheet.rows.length + (adding.get(sheet.name) ?? 0) >= sheet.capacity) { out.notAllowed.push({ txnId: id, reasonAr: `ورقة «${sheet.name}» ممتلئة` }); continue; }
    const seq = (nextSeq.get(sheet.name) ?? 0) + 1;
    nextSeq.set(sheet.name, seq);
    adding.set(sheet.name, (adding.get(sheet.name) ?? 0) + 1);
    const { row, warnings } = rowFromTxn(f, t, seq);
    out.rows.push({ sheet: sheet.name, row });
    out.toAdd.push({ txnId: id, sheet: sheet.name, seq, date: row.date!, name: row.name, fullMinor: row.full!, valueMinor: row.value, currency: sheet.currency, warnings });
  }
  out.freeAfter = f.sheets.filter((s) => adding.has(s.name)).map((s) => ({ sheet: s.name, free: s.capacity - s.rows.length - (adding.get(s.name) ?? 0) }));
  return out;
}

function send(f: SFile, txnIds: number[]) {
  writable(f);
  const p = preview(f, txnIds);
  if (fault === 'full' && p.rows.length) fail('ledger_full', `ورقة «${p.rows[0].sheet}» ممتلئة: لا صف فارغ بعد آخر حركة. رقِّ الملف إلى الشكل الجديد، أو ابدأ ملفاً جديداً برصيد مرحّل.`);
  if (!p.rows.length) fail('validation', p.notAllowed[0]?.reasonAr ?? 'كل المحدد موجود في الملف أصلاً', 'txnIds');
  for (const { sheet, row } of p.rows) f.sheets.find((s) => s.name === sheet)!.rows.push(row);
  f.updatedAt = nowIso();
  return { path: f.path, added: p.rows.length, skippedDuplicates: p.duplicates.length, sheets: [...new Set(p.rows.map((r) => r.sheet))] };
}

// ---------------------------------------------------------------- editing (ق8–ق10)
function parseMoney(text: string | undefined, field: string): number | null {
  if (text === undefined) return null;
  const t = text.trim().replace(/,/g, '');
  if (!t) return null;
  const m = /^(-)?(\d+)(?:\.(\d{1,2}))?$/.exec(t);
  if (!m) return fail('invalid_amount', 'المبلغ غير صالح', field);
  return (m[1] ? -1 : 1) * (Number(m[2]) * 100 + Number((m[3] ?? '').padEnd(2, '0')));
}

function locate(f: SFile, ref: LedgerRowRef) {
  const sh = f.sheets.find((s) => s.name === ref.sheet) ?? fail('not_found', `لا ورقة باسم «${ref.sheet}»`);
  const i = ref.row - FIRST_ROW;
  const r = sh.rows[i];
  if (!r || fingerprint(r) !== ref.fingerprint) changed();
  return { sh, i, r };
}

/** Someone typed in the workbook since it was read: nothing is written (ق10). */
function changed(f?: SFile): never {
  if (f) {
    // what the owner did by hand in Excel meanwhile: a sent transaction at the end of the sheet
    const sh = f.sheets[0];
    sh.rows.push({ ...blank(), seq: Math.max(0, ...sh.rows.map((r) => r.seq ?? 0)) + 1, date: dayStr(0), name: 'Grace Hill', kind: 'sent', value: 5000, notes: 'كُتبت يدوياً في Excel' });
  }
  return fail('ledger_changed', 'الملف تغيّر في Excel منذ آخر قراءة — حدّث الصفحة. لم يُكتب شيء.');
}

function applyInput(r: SRow, input: LedgerRowInput) {
  if (input.kind !== undefined) r.kind = input.kind;
  if (input.status !== undefined) r.status = input.status;
  if (input.match !== undefined) r.match = input.match;
  if (input.date !== undefined) { r.date = input.date || null; r.dateText = null; }
  if (input.name !== undefined) r.name = input.name.trim() || null;
  if (input.fullText !== undefined) r.full = parseMoney(input.fullText, 'fullText');
  if (input.valueText !== undefined) r.value = parseMoney(input.valueText, 'valueText');
  if (input.commissionText !== undefined) r.commissionFixed = parseMoney(input.commissionText, 'commissionText');
  for (const k of ['notes', 'description', 'method', 'network', 'payoutRef', 'wallet'] as const) {
    if (input[k] !== undefined) r[k] = input[k]!.trim() || null;
  }
  if (r.kind !== 'transfer') r.status = null;
  else if (r.status === null) r.status = 'completed';
}

function renumber(sh: SSheet) {
  // ق8: after a delete every movement of the sheet is numbered again 1..N
  sh.rows.forEach((r, i) => { r.seq = i + 1; });
}

// ---------------------------------------------------------------- files
function newFile(path: string, layout: 'legacy' | 'v2', label: string | undefined, customerId: number | null, bps: number): SFile {
  if (files.some((f) => f.path === path)) fail('duplicate', 'هذا الملف في القائمة أصلاً', 'path');
  const cap = layout === 'v2' ? 2000 : 399;
  return {
    id: ++nextId, path, label: label?.trim() || path.split(/[\\/]/).pop()!.replace(/\.xlsx$/i, ''), customerId, isDefault: files.length === 0,
    exists: true, layout, commissionBps: bps, updatedAt: layout === 'v2' ? nowIso() : null,
    sheets: [USD_SHEET, ILS_SHEET, EUR_SHEET].map((name, i) => ({ name, currency: ['USD', 'ILS', 'EUR'][i], valueCurrency: 'USD', capacity: cap, rows: [] })),
  };
}

type Args = Record<string, any>; // eslint-disable-line @typescript-eslint/no-explicit-any

export const LEDGER_COMMANDS = new Set([
  'ledger_files', 'ledger_file_link', 'ledger_file_create', 'ledger_file_convert', 'ledger_file_update', 'ledger_file_set_rate',
  'ledger_file_remove', 'ledger_view', 'ledger_send_preview', 'ledger_send', 'ledger_row_add', 'ledger_row_update', 'ledger_rows_delete',
]);

export function handleLedger(db: Db, cmd: string, a: Args): unknown {
  dbRef = db;
  switch (cmd) {
    case 'ledger_files': return [...files].sort((x, y) => Number(y.isDefault) - Number(x.isDefault) || x.id - y.id).map(fileView);
    case 'ledger_file_link': {
      const path = String(a.path);
      if (/كشف حساب/.test(path)) fail('excel_layout', 'هذا كشف حساب عميل وليس دفتر حوالات: لم أجد عمودَي «الرقم» و«اسم المرسل» في أول 10 صفوف.');
      const f = newFile(path, 'legacy', a.label, a.customerId ?? null, a.customerId ? (db.customers.find((c) => c.id === a.customerId)?.defaultCommissionBps ?? 300) : 300);
      // a linked workbook already has what the owner wrote in it
      f.sheets[0].rows = [transfer(1, 4, 'Henry Clark', 12000, 11442, '5AA10001ZZ0000001'), payout(2, 2, 5000, 'PO-1')];
      files.push(f);
      return fileView(f);
    }
    case 'ledger_file_create': {
      const customerId = a.customerId ?? null;
      const f = newFile(String(a.path), 'v2', a.label, customerId, a.commissionBps ?? 300);
      if (a.carryFromFileId) {
        const prev = view(getFile(a.carryFromFileId));
        f.sheets[0].rows.push({ ...blank(), seq: 1, date: dayStr(0), name: 'رصيد مُرحّل', kind: 'carried', value: prev.total.remainingMinor, notes: `من ${prev.file.label}` });
      }
      files.push(f);
      return fileView(f);
    }
    case 'ledger_file_convert': {
      const old = getFile(a.fileId);
      writable(old);
      if (files.some((f) => f.path === a.path)) fail('duplicate', 'هذا الملف في القائمة أصلاً', 'path');
      const f: SFile = { ...structuredClone(old), path: String(a.path), layout: 'v2', updatedAt: nowIso() };
      for (const s of f.sheets) s.capacity = 2000;
      files[files.indexOf(old)] = f;
      return fileView(f);
    }
    case 'ledger_file_update': {
      const f = getFile(a.fileId);
      if (a.label !== undefined) f.label = String(a.label).trim() || f.label;
      if (a.customerId !== undefined) f.customerId = a.customerId;
      if (a.isDefault) for (const x of files) x.isDefault = x === f;
      return fileView(f);
    }
    case 'ledger_file_set_rate': {
      const f = getFile(a.fileId);
      writable(f);
      f.commissionBps = a.commissionBps;
      f.updatedAt = nowIso();
      return fileView(f);
    }
    case 'ledger_file_remove': {
      const f = getFile(a.fileId);
      files = files.filter((x) => x !== f);
      if (f.isDefault && files[0]) files[0].isDefault = true;
      return null;
    }
    case 'ledger_view': return view(getFile(a.fileId));
    case 'ledger_send_preview': {
      const { rows: _r, ...p } = preview(getFile(a.fileId), a.txnIds ?? []);
      return p;
    }
    case 'ledger_send': return send(getFile(a.fileId), a.txnIds ?? []);
    case 'ledger_row_add': {
      const f = getFile(a.fileId);
      writable(f);
      const sh = f.sheets.find((s) => s.name === a.sheet) ?? fail('not_found', `لا ورقة باسم «${a.sheet}»`);
      if (fault === 'full' || sh.rows.length >= sh.capacity) fail('ledger_full', `ورقة «${sh.name}» ممتلئة: لا صف فارغ بعد آخر حركة. رقِّ الملف إلى الشكل الجديد، أو ابدأ ملفاً جديداً برصيد مرحّل.`);
      const r = blank();
      applyInput(r, { kind: 'transfer', ...a.input });
      if (r.value === null && r.kind !== 'transfer') fail('invalid_amount', 'أدخل المبلغ', 'valueText');
      r.seq = Math.max(0, ...sh.rows.map((x) => x.seq ?? 0)) + 1;
      if (r.kind === 'payout' && !r.name) r.name = 'payment';
      sh.rows.push(r);
      f.updatedAt = nowIso();
      return { sheet: sh.name, row: FIRST_ROW + sh.rows.length - 1, fingerprint: fingerprint(r) };
    }
    case 'ledger_row_update': {
      const f = getFile(a.fileId);
      writable(f);
      if (fault === 'changed') { fault = null; changed(f); }
      const { sh, i, r } = locate(f, a.row);
      const next = { ...r };
      applyInput(next, a.patch ?? {});
      sh.rows[i] = next;
      f.updatedAt = nowIso();
      return { sheet: sh.name, row: a.row.row, fingerprint: fingerprint(next) };
    }
    case 'ledger_rows_delete': {
      const f = getFile(a.fileId);
      writable(f);
      if (fault === 'changed') { fault = null; changed(f); }
      const refs = (a.rows ?? []) as LedgerRowRef[];
      const found = refs.map((ref) => locate(f, ref));
      for (const sh of new Set(found.map((x) => x.sh))) {
        const gone = new Set(found.filter((x) => x.sh === sh).map((x) => x.r));
        sh.rows = sh.rows.filter((r) => !gone.has(r));
        renumber(sh);
      }
      f.updatedAt = nowIso();
      return { deleted: found.length };
    }
  }
  return fail('internal', `أمر غير معروف: ${cmd}`);
}
