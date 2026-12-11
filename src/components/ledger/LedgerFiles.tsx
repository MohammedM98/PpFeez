import { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { TriangleAlert } from 'lucide-react';
import { api, native } from '@/lib/api';
import type { LedgerFile } from '@/lib/contract';
import { bpsToPercentText, formatBps, percentTextToBps } from '@/lib/money';
import { ledgerText as L } from '@/lib/strings';
import { useAction } from '@/lib/useAction';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { Select } from '@/components/ui/Field';
import { TextField } from '@/components/ui/TextField';
import { toast } from '@/components/ui/Toast';
import { PathText, openFileAction } from '@/components/customers/CustomerExcel';

/*
 * The registered ledger workbooks (plan ق1): one is the default («ملفي»), others may belong to a customer.
 * The dialogs here add, create, upgrade and change them; the ledger page and the send dialog share them.
 */

export const useLedgerFiles = () => useQuery({ queryKey: ['ledger_files'], queryFn: api.ledgerFiles });

const baseName = (path: string) => (path.split(/[\\/]/).pop() ?? path).replace(/\.xlsx$/i, '');
export const folderOf = (path: string) => path.replace(/[\\/][^\\/]*$/, '') || path;

/** "December-Paypal12" / "دفتر هشام الزعبي" */
export const ledgerTitle = (f: Pick<LedgerFile, 'label' | 'path'>) => f.label || baseName(f.path);
/** the file's owner in a few words: «ملفي» or the customer's name */
export const ledgerOwner = (f: LedgerFile) => (f.customer ? f.customer.name : L.mine);

/** Picks a workbook and adds it to the list; a sheet that is not a ledger says which heading is missing. */
export function useLinkLedger() {
  const { run } = useAction();
  const [problem, setProblem] = useState<string | null>(null);
  const link = async (customerId?: number): Promise<LedgerFile | null> => {
    const path = await native.pickLedgerXlsx();
    if (!path) return null;
    const r = await run(() => api.ledgerFileLink({ path, customerId }), undefined, { quiet: (e) => e.code === 'excel_layout' || e.code === 'duplicate' });
    if (r.ok) { toast.ok(L.linked, ledgerTitle(r.value)); return r.value; }
    if (r.error.code === 'excel_layout' || r.error.code === 'duplicate') setProblem(r.error.messageAr);
    return null;
  };
  const dialog = problem && (
    <Dialog isOpen onOpenChange={(o) => !o && setProblem(null)} width="sm" title="لم يُربط الملف"
      footer={<Button variant="secondary" onPress={() => setProblem(null)}>تم</Button>}>
      <div className="flex gap-2 rounded-card bg-warn-soft px-4 py-3 text-sm text-fg"><TriangleAlert className="mt-0.5 size-4 shrink-0 text-warn" />{problem}</div>
    </Dialog>
  );
  return { link, dialog };
}

/** «ملف جديد…» / «ملف جديد برصيد مرحّل…»: a workbook in the new layout (plan §5), for me or for a customer. */
export function NewLedgerDialog({ customerId, carryFrom, forCustomer, onClose, onCreated }: {
  customerId?: number; carryFrom?: LedgerFile; onClose: () => void; onCreated?: (f: LedgerFile) => void;
  /** «ملف لعميل…»: starts on the first customer rather than «ملفي» */
  forCustomer?: boolean;
}) {
  const { run, pending } = useAction();
  const files = useLedgerFiles();
  const customers = useQuery({ queryKey: ['customers', { active: true }], queryFn: () => api.customersList({ active: true }) });
  const [chosen, setWho] = useState<string | null>(customerId ? String(customerId) : carryFrom?.customer ? String(carryFrom.customer.id) : forCustomer ? null : 'mine');
  const who = chosen ?? (customers.data?.[0] ? String(customers.data[0].id) : 'mine');
  const customer = customers.data?.find((c) => String(c.id) === who);
  const [rate, setRate] = useState<string | null>(null);
  const rateText = rate ?? bpsToPercentText(carryFrom?.commissionBps ?? customer?.defaultCommissionBps ?? 300);
  const [label, setLabel] = useState('');
  const [carry, setCarry] = useState<string>(carryFrom ? String(carryFrom.id) : 'none');
  const [error, setError] = useState<string | null>(null);
  const bps = percentTextToBps(rateText);
  const create = async () => {
    if (bps === null) { setError('نسبة بين 0 و100'); return; }
    const name = label.trim() || (customer ? `دفتر ${customer.name}` : `PayPal-${new Date().toISOString().slice(0, 7)}`);
    const path = await native.saveXlsx(`${name}.xlsx`);
    if (!path) return;
    const r = await run(() => api.ledgerFileCreate({ path, label: label.trim() || undefined, customerId: customer?.id, commissionBps: bps, carryFromFileId: carry === 'none' ? undefined : Number(carry) }));
    if (r.ok) {
      onClose();
      onCreated?.(r.value);
      toast.action(L.created, [openFileAction(r.value.path)], ledgerTitle(r.value));
    }
  };
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="md" title={carryFrom ? 'ملف جديد برصيد مرحّل' : 'دفتر Excel جديد'}
      description="بالشكل الجديد: نوع الحركة وحالتها في عمودين، و2000 صف لكل ورقة"
      footer={<>
        <Button variant="secondary" onPress={onClose}>تراجع</Button>
        <Button variant="primary" isPending={pending} onPress={() => void create()}>اختيار مكان الحفظ وإنشاء</Button>
      </>}>
      <div className="grid grid-cols-2 gap-4">
        <div className="col-span-2 flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">لمن الدفتر</span>
          <Select label="لمن الدفتر" value={who} onChange={(k) => setWho(String(k))}
            options={[{ id: 'mine', label: L.mine }, ...(customers.data ?? []).map((c) => ({ id: String(c.id), label: c.name }))]} /></div>
        <TextField label="الاسم في القائمة" value={label} onChange={setLabel} placeholder={customer ? `دفتر ${customer.name}` : 'مثل: ديسمبر'} />
        <TextField label="نسبة العمولة" ltr suffix="%" value={rateText} onChange={(v) => { setRate(v); setError(null); }} errorMessage={error ?? undefined} description="تُكتب في الخلية M1" />
        <div className="col-span-2 flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">يبدأ بـ</span>
          <Select label="يبدأ بـ" value={carry} onChange={(k) => setCarry(String(k))}
            options={[{ id: 'none', label: 'ملف فارغ' }, ...(files.data ?? []).map((f) => ({ id: String(f.id), label: `رصيد مرحّل من ${ledgerTitle(f)}` }))]} /></div>
      </div>
    </Dialog>
  );
}

/** «ترقية إلى الشكل الجديد» (ق13): a new workbook with every movement; the old one stays on disk as it is. */
export function ConvertLedgerDialog({ file, onClose }: { file: LedgerFile; onClose: () => void }) {
  const { run, pending } = useAction();
  const go = async () => {
    const path = await native.saveXlsx(`${ledgerTitle(file)}-v2.xlsx`);
    if (!path) return;
    const r = await run(() => api.ledgerFileConvert(file.id, path));
    if (r.ok) { onClose(); toast.action('رُقّي الدفتر إلى الشكل الجديد', [openFileAction(r.value.path)], `الملف القديم باقٍ في مكانه: ${baseName(file.path)}`); }
  };
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="md" title="ترقية إلى الشكل الجديد"
      footer={<><Button variant="secondary" onPress={onClose}>تراجع</Button><Button variant="primary" isPending={pending} onPress={() => void go()}>اختيار مكان الحفظ وترقية</Button></>}>
      <div className="flex flex-col gap-3 text-sm text-fg-2">
        <p>يُنشأ ملف جديد فيه كل حركات «{ledgerTitle(file)}» بنفس الترتيب والأرقام، و«نوع الحركة» و«الحالة» في عمودين، و2000 صف لكل ورقة.</p>
        <p>الملف القديم لا يُعدَّل ويبقى في مكانه:</p>
        <PathText path={file.path} className="text-fg" />
        <p>الجديد يأخذ مكانه في القائمة.</p>
      </div>
    </Dialog>
  );
}

/** «تغيير نسبة العمولة»: writes M1 in every sheet of the workbook. */
export function RateDialog({ file, onClose }: { file: LedgerFile; onClose: () => void }) {
  const { run, pending } = useAction();
  const [text, setText] = useState(bpsToPercentText(file.commissionBps ?? 0));
  const bps = percentTextToBps(text);
  const save = async () => {
    if (bps === null) return;
    const r = await run(() => api.ledgerFileSetRate(file.id, bps), `نسبة العمولة الآن ${formatBps(bps)}`);
    if (r.ok) onClose();
  };
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="sm" title="نسبة عمولة الدفتر"
      footer={<><Button variant="secondary" onPress={onClose}>تراجع</Button><Button variant="primary" isPending={pending} isDisabled={bps === null} onPress={() => void save()}>حفظ</Button></>}>
      <TextField label="النسبة" ltr suffix="%" value={text} onChange={setText} autoFocus errorMessage={text.trim() && bps === null ? 'نسبة بين 0 و100' : undefined}
        description="تُكتب في الخلية M1 من كل ورقة؛ المعادلات تعيد حساب كل الحركات" />
    </Dialog>
  );
}

/** «ربطه بعميل»: whose ledger this is (none = ملفي). */
export function OwnerDialog({ file, onClose }: { file: LedgerFile; onClose: () => void }) {
  const { run, pending } = useAction();
  const customers = useQuery({ queryKey: ['customers', { active: true }], queryFn: () => api.customersList({ active: true }) });
  const [who, setWho] = useState(file.customer ? String(file.customer.id) : 'mine');
  const save = async () => {
    const r = await run(() => api.ledgerFileUpdate({ fileId: file.id, customerId: who === 'mine' ? null : Number(who) }), 'حُفظ');
    if (r.ok) onClose();
  };
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="sm" title="ربط الدفتر بعميل"
      footer={<><Button variant="secondary" onPress={onClose}>تراجع</Button><Button variant="primary" isPending={pending} onPress={() => void save()}>حفظ</Button></>}>
      <div className="flex flex-col gap-1.5"><span className="text-[13px] text-fg-2">العميل</span>
        <Select label="العميل" value={who} onChange={(k) => setWho(String(k))}
          options={[{ id: 'mine', label: `بلا عميل (${L.mine})` }, ...(customers.data ?? []).map((c) => ({ id: String(c.id), label: c.name }))]} /></div>
      <p className="mt-2 text-[13px] text-fg-3">دفتر العميل يُقترح عند إرسال حوالاته إلى Excel.</p>
    </Dialog>
  );
}

/** «إزالة من القائمة»: the workbook itself is not touched. */
export function RemoveLedgerDialog({ file, onClose, onRemoved }: { file: LedgerFile; onClose: () => void; onRemoved?: () => void }) {
  const qc = useQueryClient();
  const { run, pending } = useAction();
  const go = async () => {
    const r = await run(() => api.ledgerFileRemove(file.id), 'أُزيل الدفتر من القائمة');
    if (r.ok) { onClose(); onRemoved?.(); await qc.invalidateQueries(); }
  };
  return (
    <Dialog isOpen onOpenChange={(o) => !o && onClose()} width="sm" title="إزالة الدفتر من القائمة"
      footer={<><Button variant="secondary" onPress={onClose}>تراجع</Button><Button variant="danger" isPending={pending} onPress={() => void go()}>إزالة من القائمة</Button></>}>
      <div className="flex flex-col gap-1 text-sm text-fg-2"><p>لا يُحذف الملف ولا يتغيّر شيء فيه. يبقى في:</p><PathText path={file.path} className="text-fg" /><p>يمكنك ربطه من جديد لاحقاً.</p></div>
    </Dialog>
  );
}
