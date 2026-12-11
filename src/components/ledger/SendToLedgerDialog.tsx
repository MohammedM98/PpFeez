import { useMemo, useState } from 'react';
import { useNavigate } from 'react-router';
import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowDown, ArrowUp, ArrowDownUp, CalendarArrowUp, FolderOpen, TriangleAlert } from 'lucide-react';
import { api } from '@/lib/api';
import type { LedgerFile, Transaction } from '@/lib/contract';
import { ledgerText as L, rowsLabel, txnCountLabel } from '@/lib/strings';
import { useAction } from '@/lib/useAction';
import { Amount } from '@/components/ui/Amount';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Select } from '@/components/ui/Field';
import { Trunc } from '@/components/ui/Trunc';
import { toast } from '@/components/ui/Toast';
import { PathText, openFileAction } from '@/components/customers/CustomerExcel';
import { NewLedgerDialog, folderOf, ledgerOwner, ledgerTitle, useLedgerFiles, useLinkLedger } from './LedgerFiles';

/*
 * «إرسال إلى Excel» (plan §7.1): the picked transactions go to a ledger workbook in the order they were
 * picked (ق5). The list shows that order with the number each one will take, and can be reordered here.
 * Everything sent is a transfer (ق19): there is no kind to choose.
 */

/** The ledger to suggest: the customer's own when every pick belongs to one customer who has one, else the default. */
function suggest(files: LedgerFile[], txns: Transaction[]): LedgerFile | undefined {
  const owners = new Set(txns.map((t) => t.customer?.id ?? null));
  const only = owners.size === 1 ? [...owners][0] : null;
  return (only !== null ? files.find((f) => f.customer?.id === only && f.exists) : undefined) ?? files.find((f) => f.isDefault) ?? files[0];
}

export function SendToLedgerDialog({ txns, onClose, onDone }: { txns: Transaction[]; onClose: () => void; onDone?: () => void }) {
  const qc = useQueryClient();
  const navigate = useNavigate();
  const { run, pending } = useAction();
  const files = useLedgerFiles();
  const { link, dialog: linkDialog } = useLinkLedger();
  const [fileId, setFileId] = useState<number | null>(null);
  const [order, setOrder] = useState<number[]>(() => txns.map((t) => t.id));
  const [creating, setCreating] = useState(false);
  const [problem, setProblem] = useState<{ code: string; message: string } | null>(null);
  const byId = useMemo(() => new Map(txns.map((t) => [t.id, t])), [txns]);
  const target = files.data?.find((f) => f.id === fileId) ?? (files.data ? suggest(files.data, txns) : undefined);
  const preview = useQuery({
    queryKey: ['ledger_send_preview', target?.id, order],
    queryFn: () => api.ledgerSendPreview(target!.id, order),
    enabled: !!target,
    placeholderData: keepPreviousData,
  });
  const p = preview.data?.file.id === target?.id ? preview.data : undefined;

  /** swaps a line with its neighbour in the list shown (skipped ones in between don't count) */
  const move = (id: number, other: number | undefined) => setOrder((o) => {
    const i = o.indexOf(id), j = other === undefined ? -1 : o.indexOf(other);
    if (i < 0 || j < 0) return o;
    const n = [...o];
    [n[i], n[j]] = [n[j], n[i]];
    return n;
  });
  // the date is ISO text, so ordering by it is a string comparison (no arithmetic)
  const byDate = () => setOrder((o) => [...o].sort((a, b) => (byId.get(a)!.occurredAt < byId.get(b)!.occurredAt ? -1 : 1)));
  const reverse = () => setOrder((o) => [...o].reverse());

  const send = async () => {
    if (!target) return;
    setProblem(null);
    const r = await run(() => api.ledgerSend(target.id, order), undefined,
      { quiet: (e) => ['file_locked', 'ledger_full', 'excel_layout', 'ledger_changed', 'not_found'].includes(e.code) });
    if (r.ok) {
      onClose();
      onDone?.();
      toast.action(`أُرسلت ${txnCountLabel(r.value.added)} إلى ${ledgerTitle(target)}`, [openFileAction(r.value.path)],
        r.value.skippedDuplicates ? `تُخطّيت ${txnCountLabel(r.value.skippedDuplicates)} موجودة أصلاً` : r.value.sheets.join('، '));
      return;
    }
    const e = r.error;
    if (e.code === 'file_locked') setProblem({ code: e.code, message: L.locked });
    else {
      setProblem({ code: e.code, message: e.messageAr });
      if (e.code === 'ledger_changed') await qc.invalidateQueries({ queryKey: ['ledger_send_preview'] });
    }
  };
  const choose = async (k: string) => {
    if (k === 'link') { const f = await link(); if (f) setFileId(f.id); }
    else if (k === 'new') setCreating(true);
    else setFileId(Number(k));
  };

  // no ledger yet: add one first
  if (files.data && files.data.length === 0) {
    return (
      <>
        <Dialog isOpen={!creating} onOpenChange={(o) => !o && onClose()} width="sm" title="لا دفتر Excel بعد"
          footer={<>
            <Button variant="secondary" onPress={() => void choose('link')}>ربط ملف موجود…</Button>
            <Button variant="primary" onPress={() => setCreating(true)}>ملف جديد…</Button>
          </>}>
          <p className="text-sm text-fg-2">اربط ملف Excel الذي تعمل عليه (مثل December-Paypal12.xlsx)، أو أنشئ ملفاً جديداً، ثم أرسل إليه ما حدّدت.</p>
        </Dialog>
        {creating && <NewLedgerDialog onClose={() => setCreating(false)} onCreated={(f) => setFileId(f.id)} />}
        {linkDialog}
      </>
    );
  }

  const nothing = !!p && p.toAdd.length === 0;
  const sheets = new Set(p?.toAdd.map((x) => x.sheet));
  const reasons = p ? [...new Set(p.notAllowed.map((x) => x.reasonAr))] : [];
  return (
    <>
      <Dialog isOpen={!creating} onOpenChange={(o) => !o && onClose()} width="lg" title={L.send}
        description="تُكتب في آخر الملف بالترتيب الذي حدّدتها به؛ غيّره هنا إن أردت"
        footer={<>
          <Button variant="secondary" onPress={onClose}>تراجع</Button>
          <Button variant="primary" isPending={pending} isDisabled={!p || nothing} onPress={() => void send()}>
            {target ? `إرسال إلى ${ledgerTitle(target)}` : 'إرسال'}
          </Button>
        </>}>
        <div className="flex flex-col gap-4">
          <section aria-label="الوجهة" className="flex items-start gap-3 rounded-card border border-line bg-raised/40 p-3">
            <div className="min-w-0 flex-1">
              <div className="flex items-baseline gap-2">
                <span className="truncate text-[15px] font-medium text-fg" data-testid="ledger-target">{target ? ledgerTitle(target) : '…'}</span>
                {target && <span className="shrink-0 text-[12.5px] text-fg-3">{ledgerOwner(target)}</span>}
              </div>
              {target && <PathText path={target.path} className="mt-0.5 text-[12.5px] text-fg-3" />}
            </div>
            <Select label="تغيير الوجهة" className="w-[250px] shrink-0" value={target ? String(target.id) : null} onChange={(k) => void choose(String(k))}
              options={[
                ...(files.data ?? []).map((f) => ({ id: String(f.id), label: `${ledgerTitle(f)}${f.isDefault ? ' (الافتراضي)' : ''}` })),
                { id: 'link', label: 'ملف موجود…' },
                { id: 'new', label: 'ملف جديد…' },
              ]} />
            {target && (
              <Button size="icon" variant="quiet" aria-label="فتح المجلد" onPress={() => void run(() => api.openPath(folderOf(target.path)))}><FolderOpen /></Button>
            )}
          </section>

          {problem && (
            <div role="alert" className="flex flex-col gap-2 rounded-card bg-warn-soft px-4 py-3 text-sm text-fg">
              <div className="flex gap-2"><TriangleAlert className="mt-0.5 size-4 shrink-0 text-warn" />{problem.message}</div>
              {problem.code === 'ledger_full' && target && (
                <div className="flex gap-2 ps-6">
                  <Button size="sm" variant="secondary" onPress={() => { onClose(); navigate(`/ledger?file=${target.id}&do=convert`); }}>ترقية الملف</Button>
                  <Button size="sm" variant="secondary" onPress={() => { onClose(); navigate(`/ledger?file=${target.id}&do=carry`); }}>ملف جديد برصيد مرحّل</Button>
                </div>
              )}
            </div>
          )}

          {!p ? <p className="text-sm text-fg-3" role="status">{preview.isError ? 'تعذّرت قراءة الملف.' : 'جارٍ قراءة الملف…'}</p> : (
            <>
              <section aria-labelledby="ledger-add-h">
                <div className="mb-1.5 flex items-center gap-2">
                  <h3 id="ledger-add-h" className="me-auto text-sm font-medium text-fg">
                    {p.toAdd.length ? <>سيُضاف <span className="num">{p.toAdd.length}</span> <span className="font-normal text-fg-3">بهذا الترتيب</span></> : 'لا شيء جديد يُضاف'}
                  </h3>
                  {p.toAdd.length > 1 && <>
                    <Button size="sm" variant="quiet" onPress={byDate}><CalendarArrowUp />حسب التاريخ</Button>
                    <Button size="sm" variant="quiet" onPress={reverse}><ArrowDownUp />عكس الترتيب</Button>
                  </>}
                </div>
                {p.toAdd.length > 0 && (
                  <ol aria-label="ترتيب الإرسال" className="max-h-[300px] divide-y divide-line overflow-auto rounded-card border border-line">
                    {p.toAdd.map((l, i) => (
                      <li key={l.txnId} data-txn={l.txnId} className="grid grid-cols-[28px_64px_86px_1fr_auto_60px] items-center gap-3 py-1.5 pe-2 ps-3 text-[13px]">
                        <span className="num grid size-6 place-items-center rounded-full bg-accent-soft text-[12px] font-medium text-accent-ink" aria-label={`الترتيب ${i + 1}`}>{i + 1}</span>
                        <span className="num text-fg-2" title={`رقم الحركة في الورقة${sheets.size > 1 ? `: ${l.sheet}` : ''}`}><bdi dir="ltr">#{l.seq}</bdi></span>
                        <bdi dir="ltr" className="num text-right text-fg-2">{l.date}</bdi>
                        <div className="min-w-0">
                          <Trunc className="text-fg">{l.name || '—'}</Trunc>
                          {(l.warnings.length > 0 || sheets.size > 1) && (
                            <div className="truncate text-[12px]">
                              {sheets.size > 1 && <span className="text-fg-3">{l.sheet}</span>}
                              {l.warnings.map((w) => <span key={w} className="ms-2 first:ms-0 text-warn">{w}</span>)}
                            </div>
                          )}
                        </div>
                        <Amount minor={l.fullMinor} currency={l.currency} />
                        <span className="flex justify-end">
                          <Button size="icon" variant="quiet" aria-label={`تقديم ${l.name ?? ''}`} isDisabled={i === 0} onPress={() => move(l.txnId, p.toAdd[i - 1]?.txnId)}><ArrowUp /></Button>
                          <Button size="icon" variant="quiet" aria-label={`تأخير ${l.name ?? ''}`} isDisabled={i === p.toAdd.length - 1} onPress={() => move(l.txnId, p.toAdd[i + 1]?.txnId)}><ArrowDown /></Button>
                        </span>
                      </li>
                    ))}
                  </ol>
                )}
                {p.freeAfter.some((x) => x.free < 30) && (
                  <p className="mt-1.5 text-[12.5px] text-warn">{p.freeAfter.filter((x) => x.free < 30).map((x) => `يبقى ${rowsLabel(x.free)} في «${x.sheet}» بعد الإرسال`).join(' · ')}</p>
                )}
              </section>
              {p.duplicates.length > 0 && (
                <section>
                  <h3 className="mb-1 text-sm font-medium text-fg">موجودة أصلاً: <span className="num">{p.duplicates.length}</span> <span className="font-normal text-fg-3">(تُتخطّى)</span></h3>
                  <ul className="flex flex-col gap-0.5 text-[13px] text-fg-2">
                    {p.duplicates.map((d) => (
                      <li key={d.txnId}>{byId.get(d.txnId)?.payerName ?? byId.get(d.txnId)?.payerEmail ?? '—'} <span className="text-fg-3">— في «{d.sheet}»{d.seq !== null && <> برقم <bdi dir="ltr" className="num">#{d.seq}</bdi></>}</span></li>
                    ))}
                  </ul>
                </section>
              )}
              {p.notAllowed.length > 0 && (
                <section>
                  <h3 className="mb-1 text-sm font-medium text-fg">غير ممكنة: <span className="num">{p.notAllowed.length}</span></h3>
                  <ul className="flex flex-col gap-0.5 text-[13px] text-fg-2">
                    {reasons.map((r) => <li key={r}>{r} <span className="num text-fg-3">({p.notAllowed.filter((x) => x.reasonAr === r).length})</span></li>)}
                  </ul>
                </section>
              )}
            </>
          )}
        </div>
      </Dialog>
      {creating && <NewLedgerDialog onClose={() => setCreating(false)} onCreated={(f) => setFileId(f.id)} />}
      {linkDialog}
    </>
  );
}
