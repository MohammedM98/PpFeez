import { cloneElement, useEffect, useMemo, useRef, useState, type CSSProperties, type ReactElement, type ReactNode, type TdHTMLAttributes } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query';
import { Button as RacButton } from 'react-aria-components';
import { Tooltip } from '@heroui/react';
import { MenuTrigger, Menu, MenuItem, MenuPopover } from '@/components/ui/Menu';
import { Check, ChevronDown, ChevronUp, Download, FileSpreadsheet, MoreHorizontal, Printer, Sheet, X } from 'lucide-react';
import { api, native } from '@/lib/api';
import type { Customer, CustomerExcelItemRef, ExcelStatus, LedgerEntry, Payout, Period, StatementFilter, StatementRow, Transaction, TxnAction } from '@/lib/contract';
import { formatBps } from '@/lib/money';
import { formatDateTime } from '@/lib/dates';
import { ledgerText, payoutMethod, payoutStatus, transferCountLabel } from '@/lib/strings';
import { periodLabels, presetPeriod, type PeriodPreset } from '@/lib/period';
import { useAction } from '@/lib/useAction';
import { Amount, amountFit, amountWidth } from '@/components/ui/Amount';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Checkbox, Select } from '@/components/ui/Field';
import { DateRangePicker } from '@/components/ui/DateFields';
import { HeadLabel, PickNo, SELECT_W, TableFrame, TotalsCell, TotalsTable, sumWidths } from '@/components/ui/Table';
import { Trunc } from '@/components/ui/Trunc';
import { DateTime } from '@/components/ui/DateTime';
import { toast } from '@/components/ui/Toast';
import { cx } from '@/components/ui/cx';
import { DetailPanel } from '@/components/transactions/DetailPanel';
import { InToolbar } from '@/components/layout/ToolbarSlot';
import { ColumnResizer, ColumnsMenu, colAttrs, colStyle, useColumns, type ColDef } from '@/components/ui/Columns';
import { actionLabel, useTxnActions } from '@/components/transactions/TxnActions';
import { AddRangeDialog, AddToStatementDialog, excelWhy, sendUnexported } from './CustomerExcel';
import { DeleteEntryDialog, ReverseDialog } from './EntryDialogs';
import { CancelPayoutDialog, PayoutDetailsDialog, PayoutItemsDialog } from './PayoutDialogs';
import { SendToLedgerDialog } from '@/components/ledger/SendToLedgerDialog';
import { SEND_PICKED_EVENT } from '@/lib/keys';

/*
 * SPEC 6.5: one statement per currency. Transfers (له), payouts (عليه), adjustments and reversals in
 * one table with a running balance, under the eight figures of SPEC 4.8. Every number comes from the core.
 */

type Show = NonNullable<StatementFilter['show']>;
const SHOWS: { id: Show; label: string }[] = [
  // SPEC 4.9: payouts stand on their own, so "unpaid / paid" no longer mean anything
  { id: 'all', label: 'الكل' }, { id: 'transfers', label: 'الحوالات' }, { id: 'payouts', label: 'الدفعات' },
  { id: 'not_exported', label: 'غير المُصدَّر إلى Excel' },
];

/** Typing in a field or working in a dialog: the page's single-key shortcuts stay quiet. */
const typing = (e: KeyboardEvent) => {
  const t = e.target as HTMLElement | null;
  if (t instanceof HTMLInputElement && t.type !== 'checkbox' && t.type !== 'radio') return true;
  return !!t?.closest('textarea, select, [contenteditable=true], [role=dialog], [role=menu], [role=listbox]');
};

/** amount columns sit at the end edge */
const END = new Set(['credit', 'debit', 'balance', 'gross', 'fee', 'net', 'commission']);

const keyOf = (r: StatementRow) => (r.kind === 'txn' ? `t:${r.txn.id}` : r.kind === 'payout' ? `p:${r.payout.id}` : `e:${r.entry.id}`);
const dateOf = (r: StatementRow) => (r.kind === 'txn' ? formatDateTime(r.txn.occurredAt).slice(0, 10) : r.kind === 'payout' ? r.payout.date : r.entry.entryDate);

export function Fig({ label, children, tone }: { label: string; children: ReactNode; tone?: 'accent' | 'neg' }) {
  return (
    <div className="min-w-0 flex-auto px-2 py-1">
      <div className="truncate text-[11.5px] leading-4 text-fg-3" title={label}>{label}</div>
      <div className={cx('truncate text-[13px] font-medium leading-5', tone === 'accent' ? 'text-accent-ink' : tone === 'neg' ? 'text-neg' : 'text-fg')}>{children}</div>
    </div>
  );
}

const STRIP_KEY = 'ppfeez.summaryCollapsed';
const readCollapsed = () => { try { return localStorage.getItem(STRIP_KEY) === '1'; } catch { return false; } };

/**
 * The eight figures (SPEC 4.8), as the owner's own workbook shows them, in one thin strip above the table
 * (SPEC 6.5). It folds to "المتبقي"; the choice is remembered. SPEC 4.9 dropped "غير مدفوع" and "عدد المدفوع".
 */
export function SummaryBar({ customerId, currency }: { customerId: number; currency: string }) {
  const s = useQuery({ queryKey: ['customer_summary', customerId, currency], queryFn: () => api.customerSummary(customerId, currency) }).data;
  const [collapsed, setCollapsed] = useState(readCollapsed);
  const toggle = () => {
    setCollapsed(!collapsed);
    try { localStorage.setItem(STRIP_KEY, collapsed ? '0' : '1'); } catch { /* the choice just isn't kept */ }
  };
  const money = (m: number | undefined) => (m === undefined ? '—' : <Amount minor={m} currency={currency} showCurrency={false} />);
  const owes = !!s && s.remainingMinor < 0;
  const remaining = <>{money(s?.remainingMinor)}{owes && <span className="ms-1.5 text-[12px]">عليه</span>}</>;
  return (
    <section aria-label={`ملخص ${currency}`} data-collapsed={collapsed || undefined} className="mb-2 flex shrink-0 overflow-hidden rounded-card border border-line bg-surface">
      {collapsed ? (
        <div className="flex h-8 min-w-0 flex-1 items-center gap-2 px-3 text-[13px]">
          <span className="text-fg-3">المتبقي</span>
          <span className={cx('font-medium', owes ? 'text-neg' : 'text-accent-ink')}>{remaining}</span>
        </div>
      ) : (
        <div className="flex min-w-0 flex-1 divide-x divide-x-reverse divide-line">
          <Fig label="الصافي المكتمل">{money(s?.netCompletedMinor)}</Fig>
          <Fig label="المُرسل">{money(s?.sentMinor)}</Fig>
          <Fig label="المتبقي" tone={owes ? 'neg' : 'accent'}>{remaining}</Fig>
          <Fig label="المبلغ قبل العمولة">{money(s?.grossBeforeCommissionMinor)}</Fig>
          <Fig label="إجمالي العمولة">{money(s?.commissionMinor)}</Fig>
          <Fig label="عدد المعاملات"><span className="num">{s?.txnCount ?? '—'}</span></Fig>
        </div>
      )}
      <button type="button" onClick={toggle} aria-expanded={!collapsed} aria-label={collapsed ? 'إظهار الأرقام الثمانية' : 'طيّ الأرقام'} title={collapsed ? 'إظهار الأرقام الثمانية' : 'طيّ الأرقام'}
        className="grid w-8 shrink-0 place-items-center border-s border-line text-fg-3 outline-none hover:bg-raised hover:text-fg focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-focus">
        {collapsed ? <ChevronDown className="size-4" /> : <ChevronUp className="size-4" />}
      </button>
    </section>
  );
}

/** ✓ صُدّرت / ⏳ بانتظار التصدير / — لم تُصدَّر (SPEC 6.8.3): an icon and words, never the colour alone. */
/** The files a row went to, fetched when its tooltip opens and kept for the session (SPEC 6.8.4). */
function ItemFiles({ customerId, item }: { customerId: number; item: CustomerExcelItemRef }) {
  const q = useQuery({
    queryKey: ['customer_excel_item_files', customerId, item.kind, item.id],
    queryFn: () => api.customerExcelItemFiles(customerId, item),
    staleTime: Infinity,
  });
  if (!q.data) return <span className="text-fg-3">…</span>;
  if (!q.data.length) return null;
  return (
    <ul className="mt-1 flex flex-col gap-0.5">
      {q.data.map((f) => (
        <li key={f.fileId} className="num text-[12px] text-fg-2">
          {f.label || f.path.split(/[\\/]/).pop()!.replace(/\.xlsx$/i, '')} · <DateTime iso={f.exportedAt} />
        </li>
      ))}
    </ul>
  );
}

function ExcelCell({ status, excel, customerId, item, ...td }: { status: ExcelStatus; excel: Customer['excel']; customerId: number; item: CustomerExcelItemRef } & TdHTMLAttributes<HTMLTableCellElement>) {
  if (!excel) return <td {...td} />;
  const v = {
    exported: { icon: '✓', text: 'صُدّرت', cls: 'text-pos', title: excel.filesCount > 1 ? 'صُدّرت إلى الملف الحالي' : 'في ملف العميل' },
    pending: { icon: '⏳', text: 'بانتظار', cls: 'text-warn', title: `بانتظار التصدير${excel.lastError ? `: ${excelWhy(excel.lastError)}` : ''}` },
    not_exported: { icon: '—', text: 'لم تُصدَّر', cls: 'text-fg-3', title: excel.filesCount > 1 ? 'ليست في الملف الحالي' : 'ليست في ملف العميل. حدّدها ثم «إضافة إلى ملف العميل» أو اضغط E' },
  }[status];
  return (
    <td {...td} data-excel={status}>
      <Tooltip delay={300}>
        <RacButton aria-label={`${v.text}: ${v.title}`} className={cx('inline-flex items-center gap-1 rounded-[4px] text-[12.5px] outline-none data-[focus-visible]:outline-2 data-[focus-visible]:outline-focus', v.cls)}>
          <span aria-hidden>{v.icon}</span>{v.text}
        </RacButton>
        <Tooltip.Content placement="top" className="max-w-72 text-[12.5px]">
          <div>{v.title}</div>
          {excel.filesCount > 1 && <><div className="mt-1 text-fg-3">الملفات التي صُدّرت إليها:</div><ItemFiles customerId={customerId} item={item} /></>}
        </Tooltip.Content>
      </Tooltip>
    </td>
  );
}

function SentCell({ t, onPayout }: { t: Transaction; onPayout: (id: number) => void }) {
  if (!t.payout) return <Badge tone="neutral">لا</Badge>;
  const label = t.payout.status === 'sent' ? `نعم — دفعة ${t.payout.seq}` : `مسجلة — دفعة ${t.payout.seq}`;
  return (
    <button type="button" onClick={() => onPayout(t.payout!.id)} className="rounded-[6px] outline-none focus-visible:outline-2 focus-visible:outline-focus" title="الانتقال إلى سطر الدفعة">
      <Badge tone={t.payout.status === 'sent' ? 'pos' : 'accent'}>{label}</Badge>
    </button>
  );
}

const payoutTone = { sent: 'pos', draft: 'accent', cancelled: 'outline' } as const;

export function StatementTab({ customer, currency }: { customer: Customer; currency: string }) {
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();
  const [show, setShow] = useState<Show>('all');
  const [preset, setPreset] = useState<PeriodPreset>('all');
  const [custom, setCustom] = useState<Period>({});
  // in the order they were picked (plan ق15): that is the order they go to a file
  const [picked, setPicked] = useState<string[]>([]);
  const [flash, setFlash] = useState<string | null>(null);
  const [dialog, setDialog] = useState<
    | { kind: 'reverse' | 'delete-entry'; entry: LedgerEntry }
    | { kind: 'cancel' | 'details' | 'items'; payout: Payout }
    | { kind: 'statement'; items: CustomerExcelItemRef[] }
    | { kind: 'range' }
    | { kind: 'ledger'; txns: Transaction[] }
    | null>(null);
  const anchor = useRef<string | null>(null);
  const shift = useRef(false);
  const actions = useTxnActions();
  const { run } = useAction();
  const period = preset === 'custom' ? custom : presetPeriod(preset);
  const filter: StatementFilter = { show, period: period.from || period.to ? period : undefined };
  const st = useQuery({
    queryKey: ['customer_statement', customer.id, currency, filter],
    queryFn: () => api.customerStatement(customer.id, currency, filter),
    placeholderData: keepPreviousData,
  });
  const rows = useMemo(() => st.data?.rows ?? [], [st.data]);

  // a transaction opened from search, a toast or the inbox: its panel, and a brief highlight on its row
  const detail = params.get('detail') ? Number(params.get('detail')) : null;
  useEffect(() => { if (detail !== null) setFlash(`t:${detail}`); }, [detail]);
  useEffect(() => {
    if (!flash || !rows.some((r) => keyOf(r) === flash)) return;
    document.getElementById(`row-${flash}`)?.scrollIntoView({ block: 'center' });
    const t = setTimeout(() => setFlash(null), 1800);
    return () => clearTimeout(t);
  }, [flash, rows]);
  const openDetail = (id: number | null) => {
    const p = new URLSearchParams(params);
    if (id === null) p.delete('detail'); else p.set('detail', String(id));
    setParams(p, { replace: true });
  };
  useEffect(() => setPicked([]), [show, preset, custom.from, custom.to]);

  const fit = useMemo(() => {
    const of = (f: (r: StatementRow) => number | null | undefined, extra: (number | null)[] = []) =>
      amountFit([...rows.map((r) => ({ minor: f(r), currency })), ...extra.map((minor) => ({ minor, currency }))]);
    const credit = (r: StatementRow) => (r.kind === 'txn' ? r.txn.customerAmountMinor : r.kind === 'entry' && r.entry.amountMinor > 0 ? r.entry.amountMinor : null);
    const debit = (r: StatementRow) => (r.kind === 'payout' ? r.payout.amountMinor : r.kind === 'entry' && r.entry.amountMinor < 0 ? -r.entry.amountMinor : null);
    return {
      gross: of((r) => (r.kind === 'txn' ? r.txn.grossMinor : null)),
      fee: of((r) => (r.kind === 'txn' ? r.txn.feeMinor : null)),
      net: of((r) => (r.kind === 'txn' ? r.txn.netMinor : null)),
      commission: of((r) => (r.kind === 'txn' ? r.txn.commissionMinor : null)),
      credit: of(credit), debit: of(debit),
      balance: of((r) => r.runningBalanceMinor, [st.data?.openingBalanceMinor ?? null, st.data?.closingBalanceMinor ?? null]),
    };
  }, [rows, currency, st.data]);
  const W = useMemo(() => {
    const w = {
      select: SELECT_W, seq: '60px', date: '92px',
      gross: amountWidth(fit.gross, false, 156), fee: amountWidth(fit.fee, false, 100), net: amountWidth(fit.net, false, 128),
      commission: amountWidth(fit.commission, false, 76), credit: amountWidth(fit.credit, false, 64), debit: amountWidth(fit.debit, false, 64),
      balance: amountWidth(fit.balance, false, 80), sent: '124px', method: '148px', ref: '128px', matched: '76px', notes: '140px', excel: '100px', menu: '48px',
    };
    return w;
  }, [fit]);
  // the movable columns (SPEC 6.10), in the default order: له / عليه / الرصيد / تم الإرسال first after the
  // description, so they fit at 1100 without scrolling. #, the date and ⋯ stay put.
  const defs: ColDef[] = useMemo(() => [
    { id: 'desc', label: 'البيان', hideable: false },
    { id: 'credit', label: 'له', width: W.credit, min: W.credit, hideable: false },
    { id: 'debit', label: 'عليه', width: W.debit, min: W.debit, hideable: false },
    { id: 'balance', label: 'الرصيد', width: W.balance, min: W.balance, hideable: false },
    // SPEC 4.9: payouts are no longer tied to transfers; shown on demand for payouts linked before
    { id: 'sent', label: 'تم الإرسال؟', width: W.sent, defaultHidden: true },
    { id: 'gross', label: 'المبلغ الكامل من PayPal', width: W.gross, min: amountWidth(fit.gross, false) },
    { id: 'fee', label: 'خصم PayPal', width: W.fee, min: amountWidth(fit.fee, false) },
    { id: 'net', label: 'الصافي من PayPal', width: W.net, min: amountWidth(fit.net, false) },
    { id: 'commission', label: 'العمولة', width: W.commission, min: amountWidth(fit.commission, false) },
    { id: 'method', label: 'طريقة الدفع', width: W.method },
    { id: 'ref', label: 'المرجع', width: W.ref },
    { id: 'matched', label: 'المطابقة', width: W.matched },
    { id: 'notes', label: 'ملاحظات', width: W.notes },
    { id: 'excel', label: 'Excel', width: W.excel },
  ], [W, fit]);
  const DEFAULT_ORDER = defs.map((d) => d.id);
  const cols = useColumns('statement', defs, `calc(${SELECT_W} + ${W.seq} + ${W.date})`);
  const { columns } = cols;
  const anyPinned = columns.some((c) => c.pinned);
  const widths = [W.select, W.seq, W.date, ...columns.map((c) => c.w), W.menu];
  const minWidth = sumWidths([...widths, '150px']);
  /** a row's movable cells (given in the default order) in the owner's order, pinned ones sticky */
  const place = (cells: ReactElement<{ className?: string; style?: CSSProperties }>[]) => columns.map((c) => {
    const td = cells[DEFAULT_ORDER.indexOf(c.id)];
    return cloneElement(td, {
      key: c.id, ...colAttrs(c),
      style: { ...td.props.style, ...colStyle(c) },
      className: cx(td.props.className, c.pinned && 'sticky z-[1]'),
    });
  });
  const balanceAt = columns.findIndex((c) => c.id === 'balance');

  const pickedRows = picked.flatMap((k) => rows.filter((r) => keyOf(r) === k));
  const pickNo = new Map(picked.map((k, i) => [k, i + 1]));
  const pickedTxns = pickedRows.flatMap((r) => (r.kind === 'txn' ? [r.txn] : []));
  /** a click picks one row; Shift+click picks the rows between it and the last one clicked */
  const toggle = (k: string, on: boolean) => {
    const keys = rows.map(keyOf);
    const from = anchor.current ? keys.indexOf(anchor.current) : -1;
    const to = keys.indexOf(k);
    const span = shift.current && from >= 0 && to >= 0 ? keys.slice(Math.min(from, to), Math.max(from, to) + 1) : [k];
    shift.current = false;
    anchor.current = k;
    // a Shift+click range joins the end of the order in the order the statement shows it
    setPicked((prev) => (on ? [...prev, ...span.filter((x) => !prev.includes(x))] : prev.filter((x) => !span.includes(x))));
  };
  const toPayout = (id: number) => {
    setShow('all');
    setFlash(`p:${id}`);
  };
  const excelItems = (rs: StatementRow[]): CustomerExcelItemRef[] =>
    rs.map((r) => (r.kind === 'txn' ? { kind: 'txn', id: r.txn.id } : r.kind === 'payout' ? { kind: 'payout', id: r.payout.id } : { kind: 'ledger', id: r.entry.id }));

  const exportExcel = async () => {
    const path = await native.saveXlsx(`${customer.name}-${currency}.xlsx`);
    if (!path) return;
    const r = await run(() => api.excelExportLedger(customer.id, path, currency, filter.period));
    if (r.ok) toast.ok('صُدّر كشف الحساب إلى Excel', r.value.path);
  };
  const exportCsv = async () => {
    const path = await native.saveCsv(`${customer.name}-${currency}.csv`);
    if (path) await run(() => api.ledgerExportCsv(customer.id, currency, path, filter.period), 'صُدّر الكشف');
  };
  const print = () => {
    const p = new URLSearchParams({ currency, ...(period.from ? { from: period.from } : {}), ...(period.to ? { to: period.to } : {}) });
    navigate(`/statement/${customer.id}?${p}`);
  };

  // E: the picked rows (or the row in focus) to the customer's file; Shift+E: everything not exported (SPEC 6.8.3)
  const qc = useQueryClient();
  const keys = useRef({ pickedRows, rows });
  keys.current = { pickedRows, rows };
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.code === 'KeyX' && !e.shiftKey && !e.ctrlKey && !e.metaKey && !e.altKey && !e.repeat && !typing(e) && !document.querySelector('[role=dialog]')) {
        const { pickedRows: chosen, rows: all } = keys.current;
        const focused = (document.activeElement as HTMLElement | null)?.closest('tr[id^="row-"]')?.id.slice(4);
        const txns = (chosen.length ? chosen : all.filter((r) => keyOf(r) === focused)).flatMap((r) => (r.kind === 'txn' ? [r.txn] : []));
        if (!txns.length) return;
        e.preventDefault();
        setDialog({ kind: 'ledger', txns });
        return;
      }
      if (e.code !== 'KeyE' || e.ctrlKey || e.metaKey || e.altKey || e.repeat || typing(e) || document.querySelector('[role=dialog]')) return;
      e.preventDefault();
      if (!customer.excel) { toast.error('لا ملف Excel لهذا العميل', 'أنشئ ملفاً أو اربطه من شارة Excel أعلى الصفحة.'); return; }
      if (e.shiftKey) { void sendUnexported(customer.id, qc, customer.name); return; }
      const { pickedRows: chosen, rows: all } = keys.current;
      const focused = (document.activeElement as HTMLElement | null)?.closest('tr[id^="row-"]')?.id.slice(4);
      const rs = chosen.length ? chosen : all.filter((r) => keyOf(r) === focused);
      if (rs.length) setDialog({ kind: 'statement', items: excelItems(rs) });
      else toast.error('حدّد صفاً أولاً', 'E يضيف الصفوف المحددة إلى ملف العميل، وShift+E يرسل كل غير المُصدَّر.');
    };
    // «إرسال المحدد إلى Excel» from the command palette
    const fromPalette = () => {
      const txns = keys.current.pickedRows.flatMap((r) => (r.kind === 'txn' ? [r.txn] : []));
      if (txns.length) setDialog({ kind: 'ledger', txns });
      else toast.error('حدّد حوالات أولاً', 'حدّدها بالترتيب الذي تريده في الملف، ثم «إرسال إلى Excel» أو X.');
    };
    window.addEventListener('keydown', onKey);
    window.addEventListener(SEND_PICKED_EVENT, fromPalette);
    return () => { window.removeEventListener('keydown', onKey); window.removeEventListener(SEND_PICKED_EVENT, fromPalette); };
  }, [customer.excel, customer.id, customer.name, qc]);
  const toExcel = (item: CustomerExcelItemRef) => setDialog({ kind: 'statement', items: [item] });

  const onTxnMenu = (t: Transaction, k: string) => {
    if (k === 'detail') openDetail(t.id);
    else if (k === 'excel') toExcel({ kind: 'txn', id: t.id });
    else if (k === 'match') void run(() => api.txnSetMatched([t.id], !t.matched), t.matched ? 'أُزيلت المطابقة' : 'وُضعت علامة مطابق');
    else actions.act(k as TxnAction, t);
  };

  const shows = SHOWS.filter((o) => o.id !== 'not_exported' || customer.excel);
  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <InToolbar>
        <Select label="عرض" value={show} onChange={(k) => setShow(k as Show)} className="w-[188px]" options={shows} />
        <Select label="الفترة" value={preset} onChange={(k) => setPreset(k as PeriodPreset)} className="w-[132px]"
          options={(Object.keys(periodLabels) as PeriodPreset[]).map((k) => ({ id: k, label: periodLabels[k] }))} />
        {preset === 'custom' && <DateRangePicker label="الفترة المخصّصة" value={custom} onChange={setCustom} className="w-[250px]" />}
        <div className="ms-auto" />
        <ColumnsMenu cols={cols} />
        <MenuTrigger>
          <Button variant="secondary" size="sm"><Download />تصدير وطباعة</Button>
          <MenuPopover className="min-w-56">
            <Menu onAction={(k) => {
              if (k === 'xlsx') void exportExcel();
              if (k === 'csv') void exportCsv();
              if (k === 'print') print();
              if (k === 'range') setDialog({ kind: 'range' });
              if (k === 'unexported') void sendUnexported(customer.id, qc, customer.name);
            }}>
              <MenuItem id="xlsx"><FileSpreadsheet className="size-4 text-fg-3" />تصدير Excel…</MenuItem>
              <MenuItem id="csv"><Download className="size-4 text-fg-3" />تصدير CSV…</MenuItem>
              <MenuItem id="print"><Printer className="size-4 text-fg-3" />طباعة كشف</MenuItem>
              {customer.excel && <MenuItem id="range"><FileSpreadsheet className="size-4 text-fg-3" />إضافة نطاق إلى ملف العميل…</MenuItem>}
              {customer.excel && <MenuItem id="unexported" className="justify-between gap-4">إرسال غير المُصدَّر<kbd className="num text-[12px] text-fg-3">Shift+E</kbd></MenuItem>}
            </Menu>
          </MenuPopover>
        </MenuTrigger>
      </InToolbar>

      {pickedRows.length > 0 ? (
        // two actions in view, the rest under «المزيد» (plan §7.3)
        <div className="mb-2 flex h-[46px] shrink-0 items-center gap-1 rounded-card bg-accent-soft pe-2 ps-4 text-sm" role="toolbar" aria-label="إجراءات على المحدد">
          <span className="me-3 text-fg">محدّد <span className="num">{pickedRows.length}</span></span>
          <Button size="sm" variant="quiet" onPress={() => setDialog({ kind: 'statement', items: excelItems(pickedRows) })}><FileSpreadsheet />إضافة إلى ملف العميل<kbd className="text-[12px] text-fg-3">E</kbd></Button>
          {pickedTxns.length > 0 && (
            <Button size="sm" variant="quiet" onPress={() => setDialog({ kind: 'ledger', txns: pickedTxns })}><Sheet />{ledgerText.send}<kbd className="text-[12px] text-fg-3">X</kbd></Button>
          )}
          {pickedTxns.length > 0 && (
            <MenuTrigger>
              <Button size="sm" variant="quiet" aria-label="المزيد"><MoreHorizontal />المزيد</Button>
              <MenuPopover className="min-w-44">
                <Menu aria-label="إجراءات أخرى على المحدد" onAction={(k) => {
                  if (k === 'match') void run(() => api.txnSetMatched(pickedTxns.map((t) => t.id), true), 'وُضعت علامة مطابق');
                  if (k === 'unmatch') void run(() => api.txnSetMatched(pickedTxns.map((t) => t.id), false), 'أُزيلت المطابقة');
                  if (k === 'unapprove') actions.act('unapprove', pickedTxns[0]);
                  if (k === 'delete') actions.open({ kind: 'delete', rows: pickedTxns });
                }}>
                  <MenuItem id="match">مطابق</MenuItem>
                  <MenuItem id="unmatch">إزالة المطابقة</MenuItem>
                  {pickedTxns.length === 1 && pickedRows.length === 1 ? <MenuItem id="unapprove">إلغاء الاعتماد</MenuItem> : null}
                  {pickedTxns.length === pickedRows.length ? <MenuItem id="delete" variant="danger">حذف</MenuItem> : null}
                </Menu>
              </MenuPopover>
            </MenuTrigger>
          )}
          <Button size="icon" variant="quiet" aria-label="إلغاء التحديد" className="ms-auto" onPress={() => setPicked([])}><X /></Button>
        </div>
      ) : (
        <SummaryBar customerId={customer.id} currency={currency} />
      )}

      <TableFrame fill>
        <table className="w-full table-fixed border-separate border-spacing-0 text-sm" style={{ minWidth }} aria-label={`كشف ${currency}`}>
          <colgroup>{widths.map((w, i) => <col key={i} style={{ width: w }} />)}</colgroup>
          <thead className="sticky top-0 z-10">
            <tr className="[&>th]:h-10 [&>th]:overflow-hidden [&>th]:border-b [&>th]:border-line [&>th]:bg-surface [&>th]:px-2.5 [&>th]:font-normal [&>th]:whitespace-nowrap">
              <th className="sticky z-[2] !ps-4 text-start" data-sticky="start-inner" style={{ insetInlineStart: 0 }}>
                <Checkbox aria-label="تحديد كل الأسطر" isSelected={rows.length > 0 && picked.length === rows.length}
                  isIndeterminate={picked.length > 0 && picked.length < rows.length}
                  onChange={(on) => setPicked(on ? [...picked, ...rows.map(keyOf).filter((k) => !picked.includes(k))] : [])} />
              </th>
              <th className="sticky z-[2] text-start" data-sticky="start-inner" style={{ insetInlineStart: SELECT_W }}><HeadLabel>#</HeadLabel></th>
              <th className="sticky z-[2] text-start" data-sticky={anyPinned ? 'start-inner' : 'start'} style={{ insetInlineStart: `calc(${SELECT_W} + ${W.seq})` }}><HeadLabel>التاريخ</HeadLabel></th>
              {columns.map((c) => (
                <th key={c.id} {...colAttrs(c)} style={colStyle(c)} className={cx('relative', c.pinned && 'z-[2]', END.has(c.id) ? 'text-end' : 'text-start')}>
                  <HeadLabel>{c.label}</HeadLabel>
                  <ColumnResizer col={c} onResize={(px) => cols.setWidth(c.id, px)} />
                </th>
              ))}
              <th className="sticky z-[2]" data-sticky="end" style={{ insetInlineEnd: 0 }}><span className="sr-only">إجراءات</span></th>
            </tr>
          </thead>
          <tbody className="[&>tr>td]:h-(--row-h) [&>tr>td]:border-b [&>tr>td]:border-line [&>tr>td]:px-2.5 [&>tr>td]:leading-tight [&>tr>td]:whitespace-nowrap [&>tr:last-child>td]:border-b-0">
            {st.data && period.from && (
              <tr className="t-row [--row-tint:color-mix(in_oklab,var(--raised)_40%,transparent)] text-fg-2">
                <td colSpan={3 + balanceAt}>رصيد سابق حتى <bdi dir="ltr" className="num">{period.from}</bdi></td>
                <td className="text-end"><Amount fit={fit.balance} minor={st.data.openingBalanceMinor} currency={currency} showCurrency={false} tone="signed" /></td>
                <td colSpan={columns.length - balanceAt} />
              </tr>
            )}
            {rows.map((r) => {
              const k = keyOf(r);
              const tint = flash === k ? '[--row-tint:var(--accent-soft)]'
                : r.kind === 'payout' ? '[--row-tint:color-mix(in_oklab,var(--accent)_7%,transparent)]'
                  : r.kind === 'txn' && detail === r.txn.id ? '[--row-tint:var(--raised)]' : '';
              const sel = (
                <td className="sticky z-[1] !ps-4" data-sticky="start-inner" style={{ insetInlineStart: 0 }} onClickCapture={(ev) => { shift.current = ev.shiftKey; }}>
                  <PickNo n={pickNo.get(k)} />
                  <Checkbox aria-label="تحديد السطر" isSelected={pickNo.has(k)} onChange={(on) => toggle(k, on)} />
                </td>
              );
              const seqCell = (text: ReactNode) => <td className="num sticky z-[1] text-fg-2" data-sticky="start-inner" style={{ insetInlineStart: SELECT_W }}>{text}</td>;
              const dateCell = <td className="num sticky z-[1] text-fg-2" data-sticky={anyPinned ? 'start-inner' : 'start'} style={{ insetInlineStart: `calc(${SELECT_W} + ${W.seq})` }}><bdi dir="ltr">{dateOf(r)}</bdi></td>;
              const balance = <td className="text-end font-medium"><Amount fit={fit.balance} minor={r.runningBalanceMinor} currency={currency} showCurrency={false} className={r.runningBalanceMinor < 0 ? 'text-neg' : ''} /></td>;

              if (r.kind === 'txn') {
                const t = r.txn;
                return (
                  <tr key={k} id={`row-${k}`} data-kind="txn" data-opens-detail=""
                    onDoubleClick={(ev) => { if (!(ev.target as Element).closest('button:not([data-opens-detail]), input, a, label, [role=checkbox]')) openDetail(t.id); }}
                    className={cx('t-row hover:[--row-tint:color-mix(in_oklab,var(--raised)_55%,transparent)]', tint)}>
                    {sel}
                    {seqCell(t.customerSeq !== null ? `#${t.customerSeq}` : '—')}
                    {dateCell}
                    {place([
                      <td>
                        <button type="button" data-opens-detail="" aria-label={`تفاصيل حوالة ${t.payerName || t.payerEmail || ''}`} onKeyDown={(ev) => { if (ev.key === 'Enter') { ev.preventDefault(); openDetail(t.id); } }} className="block w-full cursor-default min-w-0 text-start outline-none focus-visible:outline-2 focus-visible:outline-focus">
                          <div className="flex items-center gap-2">
                            <Trunc className="min-w-0 flex-1">حوالة من {t.payerName || t.payerEmail || '—'}</Trunc>
                            {t.holdStatus && <Badge tone="outline" className="shrink-0">{t.holdStatus === 'on_hold' ? 'محجوزة' : 'eCheck معلّق'}</Badge>}
                          </div>
                          {t.payerNote && <Trunc className="text-[12px] text-fg-3">{t.payerNote}</Trunc>}
                        </button>
                      </td>,
                      <td className="text-end"><Amount fit={fit.credit} minor={t.customerAmountMinor} currency={currency} showCurrency={false} className="font-medium text-pos" /></td>,
                      <td />,
                      balance,
                      <td><SentCell t={t} onPayout={toPayout} /></td>,
                      <td className="text-end"><Amount fit={fit.gross} minor={t.grossMinor} currency={currency} showCurrency={false} className="text-fg-2" /></td>,
                      <td className="text-end"><Amount fit={fit.fee} minor={t.feeMinor} currency={currency} showCurrency={false} className="text-fg-2" /></td>,
                      <td className="text-end"><Amount fit={fit.net} minor={t.netMinor} currency={currency} showCurrency={false} className="text-fg-2" /></td>,
                      <td className="text-end">
                        <Amount fit={fit.commission} minor={t.commissionMinor} currency={currency} showCurrency={false} className="text-fg-2" />
                        <div className="num text-[12px] text-fg-3">{t.commissionMode === 'percent' && t.commissionBps !== null ? <bdi dir="ltr">{formatBps(t.commissionBps)}</bdi> : t.commissionMode === 'fixed' ? 'ثابتة' : ''}</div>
                      </td>,
                      <td className="text-fg-3">—</td>,
                      <td className="text-[13px] text-fg-3"><div dir="ltr" className="num truncate text-right" title={t.paypalTxnId}>{t.paypalTxnId}</div></td>,
                      <td>{t.matched ? <span className="inline-flex items-center gap-1 text-[13px] text-pos"><Check className="size-3.5" strokeWidth={2.2} />مطابق</span> : <span className="text-fg-3">—</span>}</td>,
                      <td><Trunc className="text-[13px] text-fg-2">{t.note ?? ''}</Trunc></td>,
                      <ExcelCell status={t.excelStatus} excel={customer.excel} customerId={customer.id} item={{ kind: 'txn', id: t.id }} />,
                    ])}
                    <td className="sticky z-[1] pe-2" data-sticky="end" style={{ insetInlineEnd: 0 }}>
                      <MenuTrigger>
                        <Button variant="quiet" size="icon" aria-label="إجراءات الحوالة"><MoreHorizontal /></Button>
                        <MenuPopover className="min-w-52">
                          <Menu onAction={(key) => onTxnMenu(t, String(key))}>
                            <MenuItem id="detail">عرض التفاصيل</MenuItem>
                            {customer.excel && t.excelStatus !== 'exported' && <MenuItem id="excel" className="justify-between gap-4">إضافة إلى ملف العميل<kbd className="text-[12px] text-fg-3">E</kbd></MenuItem>}
                            <MenuItem id="match">{t.matched ? 'إزالة المطابقة' : 'مطابق'}</MenuItem>
                            {t.allowedActions.filter((a) => a !== 'set_matched').map((a) => (
                              <MenuItem key={a} id={a} variant={a === 'unapprove' || a === 'delete' ? 'danger' : 'default'}>{actionLabel[a]}</MenuItem>
                            ))}
                          </Menu>
                        </MenuPopover>
                      </MenuTrigger>
                    </td>
                  </tr>
                );
              }

              if (r.kind === 'payout') {
                const p = r.payout;
                const cancelled = p.status === 'cancelled';
                return (
                  <tr key={k} id={`row-${k}`} data-kind="payout" className={cx('t-row', tint, cancelled && 'text-fg-3')}>
                    {sel}
                    {seqCell(<span className="font-medium text-fg">دفعة {p.seq}</span>)}
                    {dateCell}
                    {place([
                      <td>
                        <div className="flex items-center gap-2">
                          <Trunc className={cx('min-w-0 flex-1', cancelled && 'line-through')}>دفعة {payoutMethod[p.details.method]}{p.details.platform ? ` — ${p.details.platform}` : ''}</Trunc>
                          {/* its state stays in view now that «تم الإرسال؟» is hidden by default (SPEC 4.9) */}
                          <Badge tone={payoutTone[p.status]} className="shrink-0">{payoutStatus[p.status]}</Badge>
                        </div>
                        <div className="num text-[12px] text-fg-3">{p.rangeLabel} · {transferCountLabel(p.txnCount)}</div>
                      </td>,
                      <td />,
                      <td className="text-end"><Amount fit={fit.debit} minor={p.amountMinor} currency={currency} showCurrency={false}
                        className={cx('font-medium', cancelled ? 'text-fg-3 line-through' : p.status === 'draft' ? 'text-fg-3' : 'text-fg')} /></td>,
                      balance,
                      <td><Badge tone={payoutTone[p.status]}>{payoutStatus[p.status]}</Badge></td>,
                      <td />,
                      <td />,
                      <td />,
                      <td />,
                      <td><Trunc className="text-[13px] text-fg-2">{[payoutMethod[p.details.method], p.details.platform, p.details.network].filter(Boolean).join(' · ')}</Trunc></td>,
                      <td className="text-[13px] text-fg-3">{p.details.reference && <div dir="ltr" className="num truncate text-right" title={p.details.reference}>{p.details.reference}</div>}</td>,
                      <td className="text-fg-3">—</td>,
                      <td><Trunc className="text-[13px] text-fg-2">{p.details.note ?? ''}</Trunc></td>,
                      p.status === 'sent' ? <ExcelCell status={p.excelStatus} excel={customer.excel} customerId={customer.id} item={{ kind: 'payout', id: p.id }} /> : <td />,
                    ])}
                    <td className="sticky z-[1] pe-2" data-sticky="end" style={{ insetInlineEnd: 0 }}>
                      <MenuTrigger>
                        <Button variant="quiet" size="icon" aria-label="إجراءات الدفعة"><MoreHorizontal /></Button>
                        <MenuPopover className="min-w-52">
                          <Menu onAction={(key) => (key === 'excel' ? toExcel({ kind: 'payout', id: p.id }) : setDialog({ kind: key as 'cancel' | 'details' | 'items', payout: p }))}>
                            <MenuItem id="items">الحوالات المشمولة</MenuItem>
                            {customer.excel && p.status === 'sent' && p.excelStatus !== 'exported' && <MenuItem id="excel" className="justify-between gap-4">إضافة إلى ملف العميل<kbd className="text-[12px] text-fg-3">E</kbd></MenuItem>}
                            {!cancelled && <MenuItem id="details">تعديل التفاصيل</MenuItem>}
                            {!cancelled && <MenuItem id="cancel" variant="danger">إلغاء الدفعة</MenuItem>}
                          </Menu>
                        </MenuPopover>
                      </MenuTrigger>
                    </td>
                  </tr>
                );
              }

              const e = r.entry;
              const reversed = e.reversedByEntryId !== null;
              return (
                <tr key={k} id={`row-${k}`} data-kind="entry" className={cx('t-row hover:[--row-tint:color-mix(in_oklab,var(--raised)_55%,transparent)]', tint)}>
                  {sel}
                  {seqCell(e.payoutSeq !== null ? <span className="font-medium text-fg">دفعة {e.payoutSeq}</span> : <span className="text-fg-3">—</span>)}
                  {dateCell}
                  {place([
                    <td>
                      <Trunc className={cx(reversed && 'text-fg-3 line-through decoration-fg-3/60')}>{e.description}</Trunc>
                      {(e.payoutMethod || reversed || e.reversesEntryId !== null) && (
                        <div className="text-[12px] text-fg-3">{e.payoutMethod ? payoutMethod[e.payoutMethod] : ''}{reversed ? ' عُكس بقيد لاحق' : ''}{e.reversesEntryId !== null ? ' يعكس قيداً سابقاً' : ''}</div>
                      )}
                    </td>,
                    <td className="text-end">{e.amountMinor > 0 && <Amount fit={fit.credit} minor={e.amountMinor} currency={currency} showCurrency={false} className={reversed ? 'text-fg-3 line-through' : 'text-pos'} />}</td>,
                    <td className="text-end">{e.amountMinor < 0 && <Amount fit={fit.debit} minor={-e.amountMinor} currency={currency} showCurrency={false} className={reversed ? 'text-fg-3 line-through' : ''} />}</td>,
                    balance,
                    <td className="text-fg-3">—</td>,
                    <td />,
                    <td />,
                    <td />,
                    <td />,
                    <td><Trunc className="text-[13px] text-fg-2">{e.payoutMethod ? payoutMethod[e.payoutMethod] : ''}</Trunc></td>,
                    <td className="text-[13px] text-fg-3">{e.reference && <div dir="ltr" className="truncate text-right" title={e.reference}>{e.reference}</div>}</td>,
                    <td className="text-fg-3">—</td>,
                    <td />,
                    <ExcelCell status={e.excelStatus} excel={customer.excel} customerId={customer.id} item={{ kind: 'ledger', id: e.id }} />,
                  ])}
                  <td className="sticky z-[1] pe-2" data-sticky="end" style={{ insetInlineEnd: 0 }}>
                    <MenuTrigger>
                      <Button variant="quiet" size="icon" aria-label="إجراءات القيد"><MoreHorizontal /></Button>
                      <MenuPopover className="w-60">
                        <Menu disabledKeys={['no-delete']} onAction={(key) => (key === 'excel' ? toExcel({ kind: 'ledger', id: e.id }) : setDialog({ kind: key === 'delete' ? 'delete-entry' : 'reverse', entry: e }))}>
                          {customer.excel && e.excelStatus !== 'exported' && <MenuItem id="excel" className="justify-between gap-4">إضافة إلى ملف العميل<kbd className="text-[12px] text-fg-3">E</kbd></MenuItem>}
                          {!reversed && e.reversesEntryId === null && <MenuItem id="reverse">عكس القيد</MenuItem>}
                          {e.deletable
                            ? <MenuItem id="delete" variant="danger">حذف القيد</MenuItem>
                            : <MenuItem id="no-delete" textValue="لا يمكن حذفه" className="flex-col items-start gap-0 text-[12.5px] leading-snug text-fg-3 opacity-100!">
                                <span className="text-fg-2">لا يمكن حذفه</span>{e.notDeletableReasonAr}
                              </MenuItem>}
                        </Menu>
                      </MenuPopover>
                    </MenuTrigger>
                  </td>
                </tr>
              );
            })}
            {st.data && rows.length === 0 && (
              <tr><td colSpan={columns.length + 4} className="py-10 text-center text-fg-3">{show === 'payouts' ? 'لا دفعات بعد. «تسجيل دفعة» أعلى الصفحة' : 'لا أسطر في هذه الفترة'}</td></tr>
            )}
          </tbody>
        </table>
        {st.data && (
          <TotalsTable label="الرصيد الختامي" minWidth={minWidth} widths={widths}>
            <tr>
              <TotalsCell sticky="start" colSpan={3} className="!ps-4 text-fg-2">الرصيد الختامي <span className="text-fg-3">{currency}</span></TotalsCell>
              {balanceAt > 0 && <TotalsCell colSpan={balanceAt} />}
              <TotalsCell align="end" className="text-sm font-medium"><Amount fit={fit.balance} minor={st.data.closingBalanceMinor} currency={currency} showCurrency={false} className={st.data.closingBalanceMinor < 0 ? 'text-neg' : 'text-accent-ink'} /></TotalsCell>
              {balanceAt < columns.length - 1 && <TotalsCell colSpan={columns.length - 1 - balanceAt} />}
              <TotalsCell sticky="end" />
            </tr>
          </TotalsTable>
        )}
      </TableFrame>

      {detail !== null && <DetailPanel id={detail} onClose={() => openDetail(null)} />}
      {dialog?.kind === 'reverse' && <ReverseDialog entry={dialog.entry} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'delete-entry' && <DeleteEntryDialog entry={dialog.entry} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'cancel' && <CancelPayoutDialog payout={dialog.payout} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'details' && <PayoutDetailsDialog payout={dialog.payout} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'items' && <PayoutItemsDialog payout={dialog.payout} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'range' && <AddRangeDialog customer={customer} currency={currency} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'statement' && <AddToStatementDialog customer={customer} items={dialog.items} onClose={() => setDialog(null)} onDone={() => setPicked([])} />}
      {dialog?.kind === 'ledger' && <SendToLedgerDialog txns={dialog.txns} onClose={() => setDialog(null)} onDone={() => setPicked([])} />}
    </div>
  );
}
