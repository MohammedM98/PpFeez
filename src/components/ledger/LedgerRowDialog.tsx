import { useState } from 'react';
import type { LedgerFileView, LedgerKind, LedgerMatch, LedgerRow, LedgerRowInput, LedgerSheet, LedgerStatus } from '@/lib/contract';
import { formatMinor } from '@/lib/money';
import { todayLocal } from '@/lib/dates';
import { USDT_NETWORKS, ledgerKind, ledgerMatch, ledgerStatus } from '@/lib/strings';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { DatePicker } from '@/components/ui/DateFields';
import { Select } from '@/components/ui/Field';
import { TextField } from '@/components/ui/TextField';

/*
 * One movement of a ledger sheet, added by hand or edited (plan §7.2). Amounts are sent as typed
 * (`…Text`); the core reads them and answers `invalid_amount` with the field when one is not a number.
 * An edit sends only the fields that changed (ق9).
 */

type Form = {
  kind: LedgerKind; status: LedgerStatus; match: LedgerMatch; date: string; name: string;
  fullText: string; valueText: string; commissionText: string;
  notes: string; description: string; method: string; network: string; payoutRef: string; wallet: string;
};

const text = (m: number | null, cur: string) => (m === null ? '' : formatMinor(m, cur).replace(/,/g, ''));

function fromRow(r: LedgerRow | null, kind: LedgerKind, sheet: LedgerSheet): Form {
  return {
    kind: r?.kind ?? kind, status: r?.status ?? 'completed', match: r?.match ?? (kind === 'transfer' ? 'unreviewed' : 'matched'),
    date: r?.date ?? (r ? '' : todayLocal()), name: r?.name ?? '',
    fullText: r ? text(r.fullMinor, sheet.currency) : '', valueText: r ? text(r.valueMinor, sheet.valueCurrency) : '',
    commissionText: '', notes: r?.notes ?? '', description: r?.description ?? '',
    method: r?.method ?? (kind === 'payout' ? 'USDT' : ''), network: r?.network ?? (kind === 'payout' ? 'TRC20' : ''),
    payoutRef: r?.payoutRef ?? '', wallet: r?.wallet ?? '',
  };
}

export const addTitle: Record<LedgerKind, string> = { transfer: 'حوالة يدوية', payout: 'إضافة دفعة', sent: 'معاملة إرسال', carried: 'رصيد مُرحّل' };

export function LedgerRowDialog({ view, sheet, row, kind = 'transfer', pending, errors, onSave, onClose }: {
  view: LedgerFileView; sheet: LedgerSheet; row: LedgerRow | null; kind?: LedgerKind; pending: boolean;
  /** field → message, from the core's `invalid_amount` / `validation` */
  errors: Record<string, string>;
  onSave: (input: LedgerRowInput) => void; onClose: () => void;
}) {
  const start = fromRow(row, kind, sheet);
  const [f, setF] = useState<Form>(start);
  const set = <K extends keyof Form>(k: K) => (v: Form[K]) => setF((x) => ({ ...x, [k]: v }));
  const k = f.kind;
  const usdValue = sheet.valueCurrency !== sheet.currency;
  const save = () => {
    const out: LedgerRowInput = {};
    const keys = Object.keys(f) as (keyof Form)[];
    for (const key of keys) {
      if (row && f[key] === start[key]) continue; // an edit writes only what changed
      if (!row && f[key] === '') continue;
      if (key === 'status' && k !== 'transfer') continue;
      (out as Record<string, string>)[key] = f[key];
    }
    if (!row) out.kind = k;
    onSave(out);
  };
  const title = row ? `تعديل الحركة${row.seq !== null ? ` #${row.seq}` : ''}` : addTitle[kind];
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="md" title={title}
      description={`${sheet.name} · ${view.file.label}`}
      footer={<><Button variant="secondary" onPress={onClose}>تراجع</Button><Button variant="primary" isPending={pending} onPress={save}>{row ? 'حفظ في الملف' : 'إضافة إلى الملف'}</Button></>}>
      <div className="grid grid-cols-2 gap-4">
        {row && (
          <div className="flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">نوع الحركة</span>
            <Select label="نوع الحركة" value={k} onChange={(v) => set('kind')(v as LedgerKind)}
              options={(Object.keys(ledgerKind) as LedgerKind[]).map((x) => ({ id: x, label: ledgerKind[x] }))} /></div>
        )}
        {k === 'transfer' && (
          <div className="flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">الحالة</span>
            <Select label="الحالة" value={f.status} onChange={(v) => set('status')(v as LedgerStatus)}
              options={(Object.keys(ledgerStatus) as LedgerStatus[]).map((x) => ({ id: x, label: ledgerStatus[x] }))} /></div>
        )}
        <DatePicker label="التاريخ" value={f.date || null} onChange={(v) => set('date')(v ?? '')} />
        {row && !row.date && row.dateText && <p className="self-end pb-2 text-[12.5px] text-fg-3">في الملف: «{row.dateText}»</p>}
        {(k === 'transfer' || k === 'sent') && <TextField label="الاسم" value={f.name} onChange={set('name')} autoFocus={!row} className="col-span-2" />}
        {k === 'transfer' && (
          <TextField label="المبلغ الكامل" ltr suffix={sheet.currency} placeholder="0.00" value={f.fullText} onChange={set('fullText')} errorMessage={errors.fullText} />
        )}
        <TextField label={k === 'transfer' ? (usdValue ? 'القيمة بالدولار' : 'قيمة التحويل') : 'المبلغ'} ltr suffix={sheet.valueCurrency} placeholder="0.00"
          value={f.valueText} onChange={set('valueText')} errorMessage={errors.valueText} autoFocus={!row && k !== 'transfer' && k !== 'sent'}
          description={k === 'transfer' ? (usdValue ? 'بعد التحويل؛ عليها تُحسب العمولة' : 'الصافي بعد رسوم PayPal') : undefined} />
        {k === 'transfer' && view.file.layout === 'v2' && (
          <TextField label="عمولة بمبلغ ثابت" ltr suffix={sheet.valueCurrency} placeholder="فارغ = نسبة الملف" value={f.commissionText} onChange={set('commissionText')} errorMessage={errors.commissionText} />
        )}
        {k === 'transfer' && (
          <div className="flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">المطابقة</span>
            <Select label="المطابقة" value={f.match} onChange={(v) => set('match')(v as LedgerMatch)}
              options={(Object.keys(ledgerMatch) as LedgerMatch[]).map((x) => ({ id: x, label: ledgerMatch[x] }))} /></div>
        )}
        {k === 'payout' && <>
          <TextField label="طريقة الدفع" value={f.method} onChange={set('method')} placeholder="USDT، تحويل بنكي…" />
          <div className="flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">الشبكة / المنصة</span>
            <Select label="الشبكة / المنصة" value={f.network || null} onChange={(v) => set('network')(String(v))}
              options={[...new Set([...USDT_NETWORKS.filter((n) => n !== 'أخرى'), 'Binance', 'OKX', ...(f.network ? [f.network] : [])])].map((n) => ({ id: n, label: n }))} /></div>
          <TextField label="رقم حوالة الدفعة" ltr value={f.payoutRef} onChange={set('payoutRef')} />
          <TextField label="عنوان المحفظة / الحساب" ltr value={f.wallet} onChange={set('wallet')} />
        </>}
        {row && k === 'transfer' && <TextField label="البيان" value={f.description} onChange={set('description')} className="col-span-2" />}
        <TextField label="ملاحظات" value={f.notes} onChange={set('notes')} className="col-span-2" />
        {errors.form && <p role="alert" className="col-span-2 rounded-card bg-warn-soft px-3 py-2 text-sm text-fg">{errors.form}</p>}
      </div>
    </Dialog>
  );
}
