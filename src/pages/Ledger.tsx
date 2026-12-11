import { useEffect, useMemo, useState, type KeyboardEvent as ReactKeyboardEvent, type ReactNode } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query';
import { Button as RacButton, Header, MenuSection, Separator, type Selection } from 'react-aria-components';
import {
  ChevronDown, CircleAlert, ExternalLink, FileLock2, FilePlus2, FileQuestion, FileSpreadsheet, FolderOpen, Link2, MoreHorizontal, Plus, RefreshCw, Star, Trash2, X,
} from 'lucide-react';
import { api } from '@/lib/api';
import type { LedgerFile, LedgerFileView, LedgerKind, LedgerMatch, LedgerRow, LedgerRowInput, LedgerSheet, LedgerStatus } from '@/lib/contract';
import { formatBps } from '@/lib/money';
import { ledgerKind, ledgerMatch, ledgerStatus, ledgerText as L, rowsLabel } from '@/lib/strings';
import { useAction } from '@/lib/useAction';
import { quietKey } from '@/lib/keys';
import { useScreenMemory } from '@/lib/uiPrefs';
import { PageHeader, fold } from '@/components/layout/PageHeader';
import { Amount, amountFit, amountWidth } from '@/components/ui/Amount';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { DangerConfirm } from '@/components/ui/DangerConfirm';
import { SearchField, Select } from '@/components/ui/Field';
import { Menu, MenuItem, MenuPopover, MenuTrigger } from '@/components/ui/Menu';
import { Tab, TabList, TabPanel, Tabs } from '@/components/ui/Tabs';
import { Cell, Column, Row, SELECT_W, Table, TableBody, TableFrame, TableHeader, sumWidths, tablePage } from '@/components/ui/Table';
import { ColumnResizer, ColumnsMenu, useColumns, type ColDef } from '@/components/ui/Columns';
import { DateTime } from '@/components/ui/DateTime';
import { Trunc } from '@/components/ui/Trunc';
import { toast } from '@/components/ui/Toast';
import { cx } from '@/components/ui/cx';
import { Fig } from '@/components/customers/StatementTab';
import { PathText, openFileAction } from '@/components/customers/CustomerExcel';
import { ConvertLedgerDialog, NewLedgerDialog, OwnerDialog, RateDialog, RemoveLedgerDialog, folderOf, ledgerOwner, ledgerTitle, useLedgerFiles, useLinkLedger } from '@/components/ledger/LedgerFiles';
import { LedgerRowDialog } from '@/components/ledger/LedgerRowDialog';
import { InToolbar, ToolbarSlotContext } from '@/components/layout/ToolbarSlot';

/*
 * «الدفتر» (plan §7.2): the owner's Excel workbook, read from the file on every visit (ق3). Its figures,
 * a tab per sheet, and the rows with «نوع الحركة» and «الحالة» in two columns whatever the layout (ق14).
 * Rows are edited, added and deleted in the file itself; the core renumbers after a delete (ق8).
 */

type Show = 'all' | 'transfers' | 'payouts' | 'pending' | 'unmatched';
const SHOWS: { id: Show; label: string }[] = [
  { id: 'all', label: 'الكل' }, { id: 'transfers', label: 'الحوالات' }, { id: 'payouts', label: 'الدفعات' },
  { id: 'pending', label: 'قيد الانتظار' }, { id: 'unmatched', label: 'غير المطابق' },
];
const keep = (r: LedgerRow, show: Show) =>
  show === 'all' || (show === 'transfers' ? r.kind === 'transfer' : show === 'payouts' ? r.kind === 'payout'
    : show === 'pending' ? r.status === 'pending' : r.match === 'unmatched');
const keyOf = (r: Pick<LedgerRow, 'sheet' | 'row'>) => `${r.sheet}:${r.row}`;
const END = new Set(['full', 'value', 'commission', 'net', 'balance']);

const statusTone = { completed: 'pos', pending: 'accent', failed: 'neg', refunded: 'neg' } as const;

type Dialogs =
  | { kind: 'row'; row: LedgerRow | null; add?: LedgerKind }
  | { kind: 'delete'; rows: LedgerRow[] }
  | { kind: 'new' | 'carry' | 'convert' | 'rate' | 'owner' | 'remove' | 'customer-new' }
  | null;

export function LedgerPage() {
  const [params, setParams] = useSearchParams();
  const files = useLedgerFiles();
  const memory = useScreenMemory('ledger');
  const wanted = params.get('file') ? Number(params.get('file')) : null;
  const list = files.data ?? [];
  const pick = (id: number | null | undefined) => list.find((f) => f.id === id);
  const file = pick(wanted) ?? pick(memory.saved?.fileId) ?? list.find((f) => f.isDefault) ?? list[0];
  const { remember } = memory;
  const choose = (id: number) => setParams((p) => { const n = new URLSearchParams(p); n.set('file', String(id)); return n; }, { replace: true });
  useEffect(() => { if (file) remember({ ...memory.saved, fileId: file.id }); }, [file?.id]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!files.data) return null;
  if (!file) return <div className={cx(tablePage, 'max-w-[1800px]')}><PageHeader compact title={L.title} /><Welcome onCreated={(f) => choose(f.id)} /></div>;
  return <LedgerScreen key={file.id} file={file} files={list} onChoose={choose} />;
}

// ---------------------------------------------------------------- empty and error states
function Notice({ icon, title, children, actions }: { icon: ReactNode; title: string; children?: ReactNode; actions?: ReactNode }) {
  return (
    <div className="mx-auto mt-[8vh] flex max-w-[520px] flex-col items-center gap-3 text-center" role="status">
      <span className="grid size-12 place-items-center rounded-full bg-raised text-fg-3 [&_svg]:size-6 [&_svg]:stroke-[1.5]">{icon}</span>
      <h2 className="text-[17px] font-medium text-fg">{title}</h2>
      {children && <div className="text-sm leading-relaxed text-fg-2">{children}</div>}
      {actions && <div className="mt-2 flex flex-wrap justify-center gap-2">{actions}</div>}
    </div>
  );
}

/** No ledger yet: link the workbook already in use, start a new one, or one for a customer. */
function Welcome({ onCreated }: { onCreated: (f: LedgerFile) => void }) {
  const { link, dialog } = useLinkLedger();
  const [making, setMaking] = useState<'mine' | 'customer' | null>(null);
  return (
    <>
      <Notice icon={<FileSpreadsheet />} title="دفتر Excel"
        actions={<>
          <Button variant="primary" onPress={async () => { const f = await link(); if (f) onCreated(f); }}><Link2 />ربط ملفي الموجود…</Button>
          <Button variant="secondary" onPress={() => setMaking('mine')}><FilePlus2 />ملف جديد…</Button>
          <Button variant="secondary" onPress={() => setMaking('customer')}>ملف لعميل…</Button>
        </>}>
        <p>أرسل الحوالات من «المعاملات» مباشرة إلى ملف Excel تختاره، بالترتيب الذي تحددها به. عدّل الحركات واحذفها من هنا، وتابع أرقام الملف: المرسَل والمدفوع والمتبقي.</p>
      </Notice>
      {making && <NewLedgerDialog forCustomer={making === 'customer'} onClose={() => setMaking(null)} onCreated={onCreated} />}
      {dialog}
    </>
  );
}

// ---------------------------------------------------------------- the page
function LedgerScreen({ file, files, onChoose }: { file: LedgerFile; files: LedgerFile[]; onChoose: (id: number) => void }) {
  const qc = useQueryClient();
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();
  const { run, pending } = useAction();
  const { link, dialog: linkDialog } = useLinkLedger();
  const v = useQuery({ queryKey: ['ledger_view', file.id], queryFn: () => api.ledgerView(file.id), placeholderData: keepPreviousData, enabled: file.exists });
  const [dialog, setDialog] = useState<Dialogs>(null);
  const [rowErrors, setRowErrors] = useState<Record<string, string>>({});
  const memory = useScreenMemory(`ledger:${file.id}`);
  const [sheetName, setSheetName] = useState<string | null>(memory.saved?.sheet ?? null);
  const [show, setShow] = useState<Show>((memory.saved?.show as Show) ?? 'all');
  const [search, setSearch] = useState('');
  const { remember } = memory;
  useEffect(() => { remember({ sheet: sheetName ?? undefined, show }); }, [sheetName, show, remember]);

  // ?do=convert | carry: from the «الورقة ممتلئة» message of the send dialog
  const todo = params.get('do');
  useEffect(() => {
    if (todo !== 'convert' && todo !== 'carry') return;
    setDialog({ kind: todo });
    setParams((p) => { const n = new URLSearchParams(p); n.delete('do'); return n; }, { replace: true });
  }, [todo]); // eslint-disable-line react-hooks/exhaustive-deps

  const view = v.data;
  const sheet = view?.sheets.find((s) => s.name === sheetName) ?? view?.sheets[0];
  const refresh = () => qc.invalidateQueries({ queryKey: ['ledger_view', file.id] });

  /** a write that failed: the file changed (re-read it), is open in Excel, or is full */
  const failed = async (e: { code: string; messageAr: string; field?: string }) => {
    if (e.code === 'ledger_changed') {
      await refresh();
      setDialog(null);
      toast.warn(L.changed, 'قرأت الملف من جديد؛ أعد ما كنت تفعله على الصفوف الحالية.');
    } else if (e.code === 'file_locked') toast.error('الملف مفتوح في Excel', 'أغلقه ثم أعد المحاولة؛ لم يُكتب شيء.');
    else if (e.code === 'ledger_full') toast.warn('الورقة ممتلئة', e.messageAr, [{ label: 'ترقية الملف', onPress: () => setDialog({ kind: 'convert' }) }, { label: 'ملف جديد برصيد مرحّل', onPress: () => setDialog({ kind: 'carry' }) }]);
    else if (e.field) setRowErrors({ [e.field]: e.messageAr });
    else toast.error(e.messageAr);
  };
  const quiet = { quiet: (e: { code: string; field?: string }) => ['ledger_changed', 'file_locked', 'ledger_full', 'invalid_amount', 'validation'].includes(e.code) };
  const writeRow = async (input: LedgerRowInput) => {
    if (!dialog || dialog.kind !== 'row' || !sheet) return;
    setRowErrors({});
    const r = dialog.row
      ? await run(() => api.ledgerRowUpdate(file.id, dialog.row!, input), 'حُفظ التعديل في الملف', quiet)
      : await run(() => api.ledgerRowAdd(file.id, sheet.name, input), `أُضيفت ${dialog.add ? ledgerKind[dialog.add] : 'الحركة'} في آخر «${sheet.name}»`, quiet);
    if (r.ok) setDialog(null);
    else await failed(r.error);
  };
  const quick = async (row: LedgerRow, patch: LedgerRowInput, done: string) => {
    const r = await run(() => api.ledgerRowUpdate(file.id, row, patch), done, quiet);
    if (!r.ok) await failed(r.error);
  };
  const remove = async (rows: LedgerRow[]) => {
    const r = await run(() => api.ledgerRowsDelete(file.id, rows), (x) => `حُذف ${rowsLabel(x.deleted)} من الملف، وأُعيد ترقيم الورقة`, quiet);
    setDialog(null);
    if (r.ok) setPicked(new Set());
    else await failed(r.error);
  };
  const [picked, setPicked] = useState<Selection>(new Set());
  const [slot, setSlot] = useState<HTMLSpanElement | null>(null);

  const header = (
    <PageHeader compact title={L.title}
      subtitle={<FileSwitcher file={file} files={files} onChoose={onChoose} onLink={async () => { const f = await link(); if (f) onChoose(f.id); }} onNew={() => setDialog({ kind: 'new' })} />}
      actions={<>
        <Button size="sm" variant="secondary" isDisabled={!file.exists} onPress={() => openFileAction(file.path).onPress()}><ExternalLink /><span className={fold}>فتح الملف</span></Button>
        <Button size="sm" variant="secondary" isPending={v.isFetching && !v.isLoading} onPress={() => void refresh()}><RefreshCw /><span className={fold}>تحديث</span></Button>
        <MenuTrigger>
          <Button size="sm" variant="secondary" aria-label="إجراءات الملف"><MoreHorizontal /></Button>
          <MenuPopover className="min-w-60">
            <Menu aria-label="إجراءات الملف" onAction={(k) => {
              if (k === 'link') void link().then((f) => f && onChoose(f.id));
              else if (k === 'default') void run(() => api.ledgerFileUpdate({ fileId: file.id, isDefault: true }), `«${ledgerTitle(file)}» هو الدفتر الافتراضي`);
              else if (k === 'folder') void run(() => api.openPath(folderOf(file.path)));
              else setDialog({ kind: k as 'new' | 'carry' | 'convert' | 'rate' | 'owner' | 'remove' });
            }}>
              <MenuItem id="link"><Link2 />ربط ملف موجود…</MenuItem>
              <MenuItem id="new"><FilePlus2 />ملف جديد…</MenuItem>
              <MenuItem id="carry"><FilePlus2 />ملف جديد برصيد مرحّل…</MenuItem>
              <Separator className="my-1 h-px bg-line" />
              {file.layout === 'legacy' ? <MenuItem id="convert"><FileSpreadsheet />ترقية إلى الشكل الجديد…</MenuItem> : null}
              <MenuItem id="rate" isDisabled={!file.exists}>تغيير نسبة العمولة… <span className="num ms-auto text-fg-3">{file.commissionBps !== null ? formatBps(file.commissionBps) : ''}</span></MenuItem>
              {!file.isDefault ? <MenuItem id="default"><Star />جعله الافتراضي</MenuItem> : null}
              <MenuItem id="owner">{file.customer ? 'تغيير العميل…' : 'ربطه بعميل…'}</MenuItem>
              <MenuItem id="folder"><FolderOpen />فتح المجلد</MenuItem>
              <Separator className="my-1 h-px bg-line" />
              <MenuItem id="remove" variant="danger"><Trash2 />إزالة من القائمة</MenuItem>
            </Menu>
          </MenuPopover>
        </MenuTrigger>
      </>}
    />
  );

  const err = v.error ? (v.error as unknown as { code: string; messageAr: string }) : null;
  let body: ReactNode;
  if (!file.exists || err?.code === 'not_found') {
    body = (
      <Notice icon={<FileQuestion />} title="الملف غير موجود في مكانه"
        actions={<>
          <Button variant="primary" onPress={async () => { const f = await link(); if (f) onChoose(f.id); }}><Link2 />ربط الملف من مكانه الجديد…</Button>
          <Button variant="secondary" onPress={() => setDialog({ kind: 'remove' })}>إزالة من القائمة</Button>
        </>}>
        <p>نُقل الملف أو أُعيدت تسميته أو حُذف. كان في:</p>
        <PathText path={file.path} className="mt-1 text-fg" />
      </Notice>
    );
  } else if (err?.code === 'file_locked') {
    body = (
      <Notice icon={<FileLock2 />} title="الملف مفتوح في Excel"
        actions={<Button variant="primary" isPending={v.isFetching} onPress={() => void v.refetch()}><RefreshCw />أعد المحاولة</Button>}>
        <p>{err.messageAr}</p>
      </Notice>
    );
  } else if (err) {
    body = (
      <Notice icon={<CircleAlert />} title={err.code === 'excel_layout' ? 'لا أستطيع قراءة هذا الملف كدفتر' : 'تعذّرت قراءة الملف'}
        actions={<>
          <Button variant="primary" onPress={() => void v.refetch()}><RefreshCw />أعد المحاولة</Button>
          <Button variant="secondary" onPress={() => openFileAction(file.path).onPress()}><ExternalLink />فتح الملف</Button>
        </>}>
        <p>{err.messageAr}</p>
      </Notice>
    );
  } else if (!view || !sheet) {
    body = <p className="py-10 text-center text-fg-3" role="status">جارٍ قراءة الملف…</p>;
  } else {
    body = (
      <>
        <Figures view={view} sheet={sheet} />
        <Tabs selectedKey={sheet.name} onSelectionChange={(k) => { setSheetName(String(k)); setPicked(new Set()); }} className="flex min-h-0 flex-1 flex-col">
          <div className="mb-1 flex shrink-0 flex-wrap items-center gap-x-4 gap-y-1 border-b border-line">
            <TabList aria-label="أوراق الملف">
              {view.sheets.map((s) => (
                <Tab key={s.name} id={s.name}>{s.name}<span className="num text-[12.5px] text-fg-3">{s.used}</span></Tab>
              ))}
            </TabList>
            <div className="flex min-w-0 flex-1 items-center gap-2 py-1">
              <Select label="عرض" value={show} onChange={(k) => setShow(k as Show)} className="w-[150px]" options={SHOWS} />
              <SearchField label="بحث بالاسم أو رقم المعاملة" value={search} onChange={setSearch} className="w-[230px]" />
              <div className="ms-auto" />
              <span ref={setSlot} className="contents" />
              <Button size="sm" variant="secondary" onPress={() => { setRowErrors({}); setDialog({ kind: 'row', row: null, add: 'payout' }); }}><Plus />إضافة دفعة</Button>
              <MenuTrigger>
                <Button size="sm" variant="secondary"><ChevronDown />حركة أخرى</Button>
                <MenuPopover className="min-w-48">
                  <Menu aria-label="حركة أخرى" onAction={(k) => { setRowErrors({}); setDialog({ kind: 'row', row: null, add: k as LedgerKind }); }}>
                    <MenuItem id="sent">معاملة إرسال</MenuItem>
                    <MenuItem id="carried">رصيد مُرحّل</MenuItem>
                    <MenuItem id="transfer">حوالة يدوية</MenuItem>
                  </Menu>
                </MenuPopover>
              </MenuTrigger>
            </div>
          </div>
          <ToolbarSlotContext.Provider value={slot}>
          {view.sheets.map((s) => (
            <TabPanel key={s.name} id={s.name} className="flex min-h-0 flex-1 flex-col outline-none">
              <SheetTable file={view.file} sheet={s} show={show} search={search} picked={picked} setPicked={setPicked}
                onEdit={(row) => { setRowErrors({}); setDialog({ kind: 'row', row }); }}
                onDelete={(rows) => setDialog({ kind: 'delete', rows })}
                onQuick={quick}
                onOpenTxn={(id) => navigate(`/transactions?detail=${id}`)} />
            </TabPanel>
          ))}
          </ToolbarSlotContext.Provider>
        </Tabs>
      </>
    );
  }

  return (
    <div className={cx(tablePage, 'max-w-[1800px]')}>
      {header}
      {body}
      {dialog?.kind === 'row' && view && sheet && (
        <LedgerRowDialog view={view} sheet={sheet} row={dialog.row} kind={dialog.add} pending={pending} errors={rowErrors}
          onSave={(input) => void writeRow(input)} onClose={() => setDialog(null)} />
      )}
      {dialog?.kind === 'delete' && (
        <DangerConfirm title={dialog.rows.length === 1 ? 'حذف الحركة من الملف' : `حذف ${rowsLabel(dialog.rows.length)} من الملف`}
          confirmLabel="حذف من الملف" backup="none" withReason={false} pending={pending}
          footnote="يُحفظ الملف كما كان قبل الحذف باسم ‎.previous.xlsx‎ بجانبه."
          onClose={() => setDialog(null)} onConfirm={() => remove(dialog.rows)}>
          <ul className="flex max-h-[200px] flex-col divide-y divide-line overflow-auto rounded-card border border-line">
            {dialog.rows.map((r) => (
              <li key={keyOf(r)} className="grid grid-cols-[52px_1fr_auto] items-center gap-3 px-3 py-2 text-[13px]">
                <bdi dir="ltr" className="num text-right text-fg-2">#{r.seq ?? '—'}</bdi>
                <Trunc className="text-fg">{r.name || ledgerKind[r.kind]} <span className="text-fg-3">· {ledgerKind[r.kind]}</span></Trunc>
                <Amount minor={r.valueMinor} currency={sheet?.valueCurrency ?? 'USD'} />
              </li>
            ))}
          </ul>
          <p className="text-sm text-fg-2">تُحذف من «{dialog.rows[0]?.sheet}» نفسها. الحركات بعدها تصعد صفاً، وتُعاد أرقام الورقة كلها بالترتيب (1، 2، 3…)، والمعادلات تبقى كما هي.</p>
        </DangerConfirm>
      )}
      {(dialog?.kind === 'new' || dialog?.kind === 'customer-new') && <NewLedgerDialog forCustomer={dialog.kind === 'customer-new'} onClose={() => setDialog(null)} onCreated={(f) => onChoose(f.id)} />}
      {dialog?.kind === 'carry' && <NewLedgerDialog carryFrom={file} onClose={() => setDialog(null)} onCreated={(f) => onChoose(f.id)} />}
      {dialog?.kind === 'convert' && <ConvertLedgerDialog file={file} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'rate' && <RateDialog file={file} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'owner' && <OwnerDialog file={file} onClose={() => setDialog(null)} />}
      {dialog?.kind === 'remove' && <RemoveLedgerDialog file={file} onClose={() => setDialog(null)} onRemoved={() => setParams(new URLSearchParams(), { replace: true })} />}
      {linkDialog}
    </div>
  );
}

/** The file in use, and every other registered ledger a click away. */
function FileSwitcher({ file, files, onChoose, onLink, onNew }: { file: LedgerFile; files: LedgerFile[]; onChoose: (id: number) => void; onLink: () => void; onNew: () => void }) {
  return (
    <MenuTrigger>
      <RacButton aria-label={`الدفتر: ${ledgerTitle(file)}، تغيير الملف`}
        className="inline-flex h-8 max-w-[420px] items-center gap-1.5 rounded-full border border-line px-3 text-[13px] text-fg outline-none data-[hovered]:bg-raised data-[focus-visible]:outline-2 data-[focus-visible]:outline-focus">
        <FileSpreadsheet className="size-4 shrink-0 text-fg-3" strokeWidth={1.6} />
        <span className="truncate font-medium">{ledgerTitle(file)}</span>
        <span className="shrink-0 text-fg-3">· {ledgerOwner(file)}</span>
        {file.layout && <span className="shrink-0 text-fg-3">· {file.layout === 'v2' ? 'الشكل الجديد' : 'الشكل القديم'}</span>}
        <ChevronDown className="size-3.5 shrink-0 text-fg-3" />
      </RacButton>
      <MenuPopover placement="bottom start" className="w-80">
        <Menu aria-label="الدفاتر" onAction={(k) => (k === 'link' ? onLink() : k === 'new' ? onNew() : onChoose(Number(k)))}>
          <MenuSection>
            <Header className="px-2.5 pb-1 pt-1.5 text-[12px] text-fg-3">الدفاتر</Header>
            {files.map((f) => (
              <MenuItem key={f.id} id={String(f.id)} textValue={ledgerTitle(f)} className={cx('flex-col items-stretch gap-0', f.id === file.id && 'bg-raised')}>
                <span className="flex items-center gap-2">
                  <span className="truncate text-fg">{ledgerTitle(f)}</span>
                  {f.isDefault && <Badge tone="outline" className="h-5 text-[11.5px]">الافتراضي</Badge>}
                  {!f.exists && <span className="text-[12px] text-warn">مفقود</span>}
                </span>
                <span className="text-[12px] text-fg-3">{ledgerOwner(f)}{f.updatedAt && <> · آخر كتابة <DateTime iso={f.updatedAt} /></>}</span>
              </MenuItem>
            ))}
          </MenuSection>
          <Separator className="my-1 h-px bg-line" />
          <MenuItem id="link"><Link2 />ربط ملف موجود…</MenuItem>
          <MenuItem id="new"><FilePlus2 />ملف جديد…</MenuItem>
        </Menu>
      </MenuPopover>
    </MenuTrigger>
  );
}

/** The workbook's figures (the strip of the customer page), and what needs attention under it. */
function Figures({ view, sheet }: { view: LedgerFileView; sheet: LedgerSheet }) {
  const s = view.total;
  const cur = s.currency;
  const money = (m: number) => <Amount minor={m} currency={cur} showCurrency={false} />;
  const owes = s.remainingMinor < 0;
  const free = sheet.capacity - sheet.used;
  const notes = [
    s.pending > 0 && `${s.pending} قيد الانتظار`,
    s.missingValue > 0 && `${s.missingValue} بلا قيمة بالدولار`,
    s.failed > 0 && `${s.failed} فشل`,
    free < 60 && `باقي ${rowsLabel(free)} في «${sheet.name}»`,
  ].filter(Boolean) as string[];
  return (
    <div className="mb-2 shrink-0">
      <section aria-label={`أرقام الدفتر ${cur}`} className="flex overflow-hidden rounded-card border border-line bg-surface">
        <div className="flex min-w-0 flex-1 divide-x divide-x-reverse divide-line">
          <Fig label="الإجمالي قبل العمولة">{money(s.grossMinor)}</Fig>
          <Fig label="العمولة">{money(s.commissionMinor)}</Fig>
          <Fig label="الصافي">{money(s.netMinor)}</Fig>
          <Fig label="المدفوع">{money(s.paidMinor)}</Fig>
          <Fig label="معاملات الإرسال">{money(s.sentMinor)}</Fig>
          <Fig label="المتبقي" tone={owes ? 'neg' : 'accent'}><span className="text-[14px] font-semibold"><Amount minor={s.remainingMinor} currency={cur} /></span></Fig>
          <Fig label="الحوالات"><span className="num">{s.transfers}</span></Fig>
          <Fig label="الدفعات"><span className="num">{s.payouts}</span></Fig>
          <Fig label="غير المطابق"><span className={cx('num', s.unmatched > 0 && 'text-warn')}>{s.unmatched}</span></Fig>
        </div>
      </section>
      {notes.length > 0 && (
        <p className="mt-1.5 flex items-center gap-1.5 px-1 text-[12.5px] text-warn" data-testid="ledger-notes">
          <CircleAlert className="size-3.5 shrink-0" />{notes.join(' · ')}
        </p>
      )}
    </div>
  );
}

// ---------------------------------------------------------------- the rows of one sheet
function SheetTable({ file, sheet, show, search, picked, setPicked, onEdit, onDelete, onQuick, onOpenTxn }: {
  file: LedgerFile; sheet: LedgerSheet; show: Show; search: string; picked: Selection; setPicked: (s: Selection) => void;
  onEdit: (r: LedgerRow) => void; onDelete: (rs: LedgerRow[]) => void; onQuick: (r: LedgerRow, patch: LedgerRowInput, done: string) => void; onOpenTxn: (id: number) => void;
}) {
  const [rowMenu, setRowMenu] = useState<{ r: LedgerRow; el: HTMLElement } | null>(null);
  const q = search.trim().toLowerCase();
  const rows = useMemo(() => sheet.rows.filter((r) => keep(r, show) && (!q || [r.name, r.paypalTxnId, r.notes, r.payerEmail, r.payoutRef, String(r.seq ?? '')]
    .some((x) => x?.toLowerCase().includes(q)))), [sheet.rows, show, q]);
  const pickedRows = picked === 'all' ? rows : rows.filter((r) => picked.has(keyOf(r)));
  const vc = sheet.valueCurrency;
  const fit = useMemo(() => {
    const of = (f: (r: LedgerRow) => number | null, cur: string) => amountFit(sheet.rows.map((r) => ({ minor: f(r), currency: cur })));
    return {
      full: of((r) => r.fullMinor, sheet.currency), value: of((r) => r.valueMinor, vc), commission: of((r) => r.commissionMinor, vc),
      net: of((r) => r.netMinor, vc), balance: of((r) => r.balanceMinor, vc),
    };
  }, [sheet, vc]);
  const W = {
    seq: '44px', date: '92px', menu: '44px', kind: '76px', status: '100px', match: '80px', notes: '100px', paypal: '168px', method: '104px', network: '96px',
    full: amountWidth(fit.full, true, 110), value: amountWidth(fit.value, false, 100), commission: amountWidth(fit.commission, false, 76),
    net: amountWidth(fit.net, false, 72), balance: amountWidth(fit.balance, false, 80),
  };
  const defs: ColDef[] = [
    { id: 'name', label: L.cols.name, hideable: false },
    { id: 'kind', label: L.cols.kind, width: W.kind, hideable: false },
    { id: 'status', label: L.cols.status, width: W.status, hideable: false },
    { id: 'full', label: L.cols.full, width: W.full, min: amountWidth(fit.full, true) },
    { id: 'value', label: sheet.valueCurrency !== sheet.currency ? 'القيمة بالدولار' : L.cols.value, width: W.value, min: amountWidth(fit.value, false), hideable: false },
    { id: 'commission', label: L.cols.commission, width: W.commission, min: amountWidth(fit.commission, false), defaultHidden: true },
    { id: 'net', label: L.cols.net, width: W.net, min: amountWidth(fit.net, false), defaultHidden: true },
    { id: 'balance', label: L.cols.balance, width: W.balance, min: amountWidth(fit.balance, false), hideable: false },
    { id: 'match', label: L.cols.match, width: W.match },
    { id: 'notes', label: L.cols.notes, width: W.notes },
    { id: 'paypal', label: L.cols.paypal, width: W.paypal, defaultHidden: true },
    { id: 'method', label: L.cols.method, width: W.method, defaultHidden: true },
    { id: 'network', label: L.cols.network, width: W.network, defaultHidden: true },
  ];
  const cols = useColumns('ledger', defs, `calc(${SELECT_W} + ${W.seq} + ${W.date})`);
  const { columns } = cols;
  const anyPinned = columns.some((c) => c.pinned);
  const minWidth = sumWidths([SELECT_W, W.seq, W.date, ...columns.map((c) => c.w), W.menu, '120px']);
  const colKey = columns.map((c) => `${c.id}:${c.w}:${c.pinned}`).join('|');
  const byKey = useMemo(() => new Map(rows.map((r) => [keyOf(r), r])), [rows]);

  // F2 / Enter edits, Delete deletes the picked rows (or the one in focus): each opens its dialog
  // one click does nothing (the empty row action; the tick box picks); a double click, Enter or F2 opens it
  const onRowEnter = (e: ReactKeyboardEvent) => {
    if (e.key !== 'Enter' || quietKey(e.nativeEvent) || !(e.target as Element).matches('[role=row][data-key]')) return;
    const r = byKey.get((e.target as HTMLElement).dataset.key ?? '');
    if (!r) return;
    e.preventDefault();
    e.stopPropagation();
    onEdit(r);
  };
  const onKey = (e: ReactKeyboardEvent) => {
    if (quietKey(e.nativeEvent)) return;
    const rowEl = (document.activeElement as HTMLElement | null)?.closest<HTMLElement>('[role=row][data-key]');
    const focused = rowEl ? byKey.get(rowEl.dataset.key!) : undefined;
    if (e.key === 'F2' && focused) { e.preventDefault(); onEdit(focused); }
    else if (e.key === 'Delete') {
      const rs = pickedRows.length ? pickedRows : focused ? [focused] : [];
      if (rs.length) { e.preventDefault(); onDelete(rs); }
    }
  };

  return (
    <div className="flex min-h-0 flex-1 flex-col" onKeyDown={onKey} onKeyDownCapture={onRowEnter}
      onDoubleClick={(e) => {
        const el = e.target as Element;
        if (el.closest('button, input, a, label, [role=checkbox]')) return;
        const r = byKey.get(el.closest<HTMLElement>('tbody [role=row][data-key]')?.dataset.key ?? '');
        if (r) onEdit(r);
      }}>
      <InToolbar><ColumnsMenu cols={cols} /></InToolbar>
      {pickedRows.length > 0 && (
        <div className="mb-2 flex h-[46px] shrink-0 items-center gap-1 rounded-card bg-accent-soft pe-2 ps-4 text-sm" role="toolbar" aria-label="إجراءات على المحدد">
          <span className="me-3 text-fg">محدّد <span className="num">{pickedRows.length}</span></span>
          <Button size="sm" variant="quiet" className="text-neg" onPress={() => onDelete(pickedRows)}><Trash2 />حذف المحدد<kbd className="text-[12px] text-fg-3">Delete</kbd></Button>
          <Button size="icon" variant="quiet" aria-label="إلغاء التحديد" className="ms-auto" onPress={() => setPicked(new Set())}><X /></Button>
        </div>
      )}
      <TableFrame fill>
        <Table aria-label={`ورقة ${sheet.name}`} selectionMode="multiple" selectionBehavior="toggle" selectedKeys={picked} onSelectionChange={setPicked}
          onRowAction={() => {}} minWidth={minWidth}>
          <TableHeader>
            <Column id="seq" isRowHeader width={W.seq} sticky="start" stickyOffset={SELECT_W} inner>{L.cols.seq}</Column>
            <Column id="date" width={W.date} sticky="start" stickyOffset={`calc(${SELECT_W} + ${W.seq})`} inner={anyPinned}>{L.cols.date}</Column>
            {columns.map((c) => (
              <Column key={c.id} id={c.id} align={END.has(c.id) ? 'end' : 'start'} width={c.w} sticky={c.pinned ? 'start' : undefined} stickyOffset={c.offset}
                inner={c.pinned && !c.last} data-col={c.id} className="relative">
                {c.label}
                <ColumnResizer col={c} onResize={(px) => cols.setWidth(c.id, px)} />
              </Column>
            ))}
            <Column id="menu" width={W.menu} sticky="end"><span className="sr-only">إجراءات</span></Column>
          </TableHeader>
          <TableBody items={rows} dependencies={[fit, colKey, rowMenu, file.layout]} renderEmptyState={() => (
            <div className="py-14 text-center">
              <p className="text-fg-2">{sheet.rows.length ? 'لا صفوف بهذا الفلتر' : `«${sheet.name}» فارغة`}</p>
              {!sheet.rows.length && <p className="mt-1 text-[13px] text-fg-3">أرسل إليها من «المعاملات»: حدّد الحوالات ثم «إرسال إلى Excel» أو X.</p>}
            </div>
          )}>
            {(r) => {
              const tint = r.kind === 'payout' ? '[--row-tint:color-mix(in_oklab,var(--accent)_7%,transparent)]'
                : r.kind === 'carried' || r.kind === 'sent' ? '[--row-tint:color-mix(in_oklab,var(--raised)_45%,transparent)]' : '';
              return (
                <Row id={keyOf(r)} className={tint} data-kind={r.kind}>
                  <Cell sticky="start" stickyOffset={SELECT_W} inner><span className="num text-fg-2">{r.seq ?? '—'}</span></Cell>
                  <Cell sticky="start" stickyOffset={`calc(${SELECT_W} + ${W.seq})`} inner={anyPinned}>
                    {r.date ? <bdi dir="ltr" className="num text-fg-2">{r.date}</bdi>
                      : <div dir="ltr" title={`تاريخ لم أفهمه؛ يبقى كما كتبته: ${r.dateText ?? ''}`} className="num truncate text-right text-[12.5px] text-warn">{r.dateText ?? '—'}</div>}
                  </Cell>
                  {columns.map((c) => {
                    const g = { sticky: c.pinned ? 'start' as const : undefined, stickyOffset: c.offset, inner: c.pinned && !c.last };
                    switch (c.id) {
                      case 'name': return (
                        <Cell key={c.id} {...g}>
                          <Trunc className={r.kind !== 'transfer' ? 'text-fg-2' : ''}>{r.kind === 'payout' && (!r.name || r.name === 'payment') ? `دفعة ${r.method ?? ''}`.trim() : r.name || '—'}</Trunc>
                          {r.description && r.kind === 'transfer' && <Trunc className="text-[12px] text-fg-3">{r.description}</Trunc>}
                        </Cell>
                      );
                      case 'kind': return <Cell key={c.id} {...g}><span className={r.kind === 'transfer' ? 'text-fg-2' : 'font-medium text-fg'}>{ledgerKind[r.kind]}</span></Cell>;
                      case 'status': return <Cell key={c.id} {...g}>{r.status ? <Badge tone={statusTone[r.status]} dot>{ledgerStatus[r.status]}</Badge> : <span className="text-fg-3">—</span>}</Cell>;
                      case 'full': return <Cell key={c.id} {...g} align="end"><Amount fit={fit.full} minor={r.fullMinor} currency={sheet.currency} className="text-fg-2" /></Cell>;
                      case 'value': return (
                        <Cell key={c.id} {...g} align="end">
                          {r.valueMinor === null && r.kind === 'transfer'
                            ? <Badge tone="warn">بلا قيمة</Badge>
                            : <Amount fit={fit.value} minor={r.valueMinor} currency={vc} showCurrency={false} className={r.kind === 'payout' || r.kind === 'sent' ? 'text-fg' : ''} />}
                        </Cell>
                      );
                      case 'commission': return (
                        <Cell key={c.id} {...g} align="end">
                          <Amount fit={fit.commission} minor={r.commissionMinor} currency={vc} showCurrency={false} className="text-fg-2" />
                          {r.commissionBps !== null && <div className="num text-[12px] text-fg-3"><bdi dir="ltr">{formatBps(r.commissionBps)}</bdi></div>}
                        </Cell>
                      );
                      case 'net': return <Cell key={c.id} {...g} align="end"><Amount fit={fit.net} minor={r.netMinor} currency={vc} showCurrency={false} className={(r.netMinor ?? 0) < 0 ? 'text-neg' : ''} /></Cell>;
                      case 'balance': return <Cell key={c.id} {...g} align="end"><Amount fit={fit.balance} minor={r.balanceMinor} currency={vc} showCurrency={false} className={cx('font-medium', (r.balanceMinor ?? 0) < 0 && 'text-neg')} /></Cell>;
                      case 'match': return <Cell key={c.id} {...g}><MatchText m={r.match} /></Cell>;
                      case 'notes': return <Cell key={c.id} {...g}><Trunc className="text-[13px] text-fg-2">{r.notes ?? ''}</Trunc></Cell>;
                      case 'paypal': return <Cell key={c.id} {...g}><div dir="ltr" className="num truncate text-right text-[12.5px] text-fg-3" title={r.paypalTxnId ?? ''}>{r.paypalTxnId ?? ''}</div></Cell>;
                      case 'method': return <Cell key={c.id} {...g}><Trunc className="text-[13px] text-fg-2">{r.method ?? ''}</Trunc></Cell>;
                      default: return <Cell key={c.id} {...g}><Trunc className="text-[13px] text-fg-2">{r.network ?? ''}</Trunc></Cell>;
                    }
                  })}
                  <Cell sticky="end" className="pe-2">
                    <Button variant="quiet" size="icon" aria-label="إجراءات الحركة" aria-haspopup="menu" aria-expanded={rowMenu?.r === r}
                      onPress={(e) => setRowMenu({ r, el: e.target as HTMLElement })}><MoreHorizontal /></Button>
                  </Cell>
                </Row>
              );
            }}
          </TableBody>
        </Table>
        {rowMenu && (
          <MenuPopover triggerRef={{ current: rowMenu.el }} isOpen className="min-w-56"
            onOpenChange={(o) => { if (!o) { const el = rowMenu.el; setRowMenu(null); requestAnimationFrame(() => el.isConnected && el.focus()); } }}>
            <Menu aria-label="إجراءات الحركة" autoFocus="first" onAction={(k) => {
              const r = rowMenu.r;
              setRowMenu(null);
              const key = String(k);
              if (key === 'edit') onEdit(r);
              else if (key === 'delete') onDelete([r]);
              else if (key === 'txn' && r.txnId !== null) onOpenTxn(r.txnId);
              else if (key.startsWith('status:')) { const st = key.slice(7) as LedgerStatus; onQuick(r, { status: st }, `الحالة: ${ledgerStatus[st]}`); }
              else if (key.startsWith('match:')) { const m = key.slice(6) as LedgerMatch; onQuick(r, { match: m }, `المطابقة: ${ledgerMatch[m]}`); }
            }}>
              <MenuItem id="edit" className="justify-between gap-4">تعديل<kbd className="num text-[12px] text-fg-3">F2</kbd></MenuItem>
              {rowMenu.r.kind === 'transfer' ? (
                <MenuSection>
                  <Header className="px-2.5 pb-0.5 pt-1.5 text-[12px] text-fg-3">الحالة</Header>
                  {(Object.keys(ledgerStatus) as LedgerStatus[]).map((st) => (
                    <MenuItem key={st} id={`status:${st}`} isDisabled={rowMenu.r.status === st}>{ledgerStatus[st]}{rowMenu.r.status === st && <span className="ms-auto text-[12px] text-fg-3">الحالية</span>}</MenuItem>
                  ))}
                </MenuSection>
              ) : null}
              {rowMenu.r.kind === 'transfer' ? (
                <MenuSection>
                  <Header className="px-2.5 pb-0.5 pt-1.5 text-[12px] text-fg-3">المطابقة</Header>
                  {(Object.keys(ledgerMatch) as LedgerMatch[]).map((m) => (
                    <MenuItem key={m} id={`match:${m}`} isDisabled={rowMenu.r.match === m}>{ledgerMatch[m]}{rowMenu.r.match === m && <span className="ms-auto text-[12px] text-fg-3">الحالية</span>}</MenuItem>
                  ))}
                </MenuSection>
              ) : null}
              {rowMenu.r.txnId !== null ? <MenuItem id="txn">فتح المعاملة في البرنامج</MenuItem> : null}
              <MenuItem id="delete" variant="danger" className="justify-between gap-4">حذف من الملف<kbd className="num text-[12px] text-fg-3">Delete</kbd></MenuItem>
            </Menu>
          </MenuPopover>
        )}
      </TableFrame>
    </div>
  );
}

function MatchText({ m }: { m: LedgerMatch | null }) {
  if (!m) return <span className="text-fg-3">—</span>;
  const v = { matched: ['✓', 'text-pos'], unmatched: ['!', 'text-warn'], unreviewed: ['·', 'text-fg-3'] }[m];
  return <span className={cx('inline-flex items-center gap-1 text-[13px]', v[1])}><span aria-hidden>{v[0]}</span>{ledgerMatch[m]}</span>;
}
