// All interface text lives here (SPEC §2). Modern Standard Arabic, one register.
import type { LedgerKind, LedgerMatch, LedgerStatus, LedgerType, ParseStatus, PayoutMethod, PullRange, TxnStatus, TxnType } from './contract';

export const nav = {
  dashboard: 'لوحة التحكم',
  transactions: 'المعاملات',
  customers: 'العملاء',
  ledger: 'الدفتر',
  emails: 'الرسائل',
  settings: 'الإعدادات',
  lock: 'قفل البرنامج',
  theme: 'المظهر',
};

export const txnStatus: Record<TxnStatus, string> = {
  unassigned: 'غير مخصّصة',
  pending_approval: 'بانتظار الموافقة',
  approved: 'معتمدة',
  excluded: 'مستبعدة',
};

export const txnType: Record<TxnType, string> = { payment: 'دفعة', refund: 'استرداد', reversal: 'عكس' };

export const ledgerType: Record<LedgerType, string> = { credit: 'اعتماد', payout: 'دفعة', adjustment: 'تسوية', reversal: 'عكس' };

export const payoutMethod: Record<PayoutMethod, string> = {
  usdt: 'USDT', bank: 'تحويل بنكي', cash: 'نقداً', paypal: 'PayPal', wise: 'Wise', western_union: 'ويسترن يونيون', other: 'أخرى',
};

export const parseStatus: Record<ParseStatus, string> = { failed: 'فاشلة', ignored: 'متجاهلة', parsed: 'محلَّلة' };

export const txn = {
  title: 'المعاملات',
  pull: 'سحب المعاملات',
  addManual: 'إضافة معاملة يدوياً',
  tabAll: 'الكل',
  search: 'بحث بالمرسل أو الإيميل أو رقم المعاملة',
  allCurrencies: 'كل العملات',
  allCustomers: 'كل العملاء',
  allMailboxes: 'كل صناديق البريد',
  needsFeeOnly: 'تحتاج رسوم فقط',
  needsFee: 'تحتاج رسوم',
  estimated: 'تقديري',
  cols: {
    date: 'التاريخ', payer: 'المرسل', payerNote: 'ملاحظة المرسل', gross: 'الأصلي', fee: 'الرسوم', net: 'الصافي',
    customer: 'العميل', commission: 'العمولة', toCustomer: 'للعميل', status: 'الحالة',
  },
  totals: 'إجمالي المعروض',
  refunded: 'تم استردادها',
  detail: {
    breakdown: 'تفصيل الحساب', gross: 'الأصلي', fee: 'رسوم PayPal', net: 'الصافي', commission: 'عمولتي', toCustomer: 'للعميل',
    history: 'سجل التغييرات', viewEmail: 'عرض الرسالة الأصلية', myNote: 'ملاحظتي', paypalId: 'رقم معاملة PayPal', mailbox: 'البريد',
  },
};

/** "معاملة واحدة" / "معاملتان" / "3 معاملات" / "11 معاملة": Arabic counted noun. */
export function txnCountLabel(n: number): string {
  if (n === 1) return 'معاملة واحدة';
  if (n === 2) return 'معاملتان';
  return n >= 3 && n <= 10 ? `${n} معاملات` : `${n} معاملة`;
}

/** "حوالة واحدة" / "حوالتان" / "3 حوالات" / "11 حوالة" (SPEC 4.8 transfers). */
export function transferCountLabel(n: number): string {
  if (n === 1) return 'حوالة واحدة';
  if (n === 2) return 'حوالتان';
  return n >= 3 && n <= 10 ? `${n} حوالات` : `${n} حوالة`;
}

export const payoutStatus = { draft: 'مسجلة (لم تُرسل)', sent: 'تم الإرسال', cancelled: 'ملغاة' } as const;
export const USDT_NETWORKS = ['TRC20', 'ERC20', 'BEP20', 'أخرى'];

/** "آخر 7 أيام" / "آخر 30 يوماً": Arabic counted noun (3–10 plural, 11+ singular accusative). */
export function daysLabel(n: number): string {
  if (n === 1) return 'آخر يوم';
  if (n === 2) return 'آخر يومين';
  return n <= 10 ? `آخر ${n} أيام` : `آخر ${n} يوماً`;
}

/** Text form of a pull range. `between` keeps the dates LTR with isolates so the arrow stays put. */
export function pullRangeLabel(r: PullRange | undefined | null, short = false): string {
  const fresh = short ? 'الجديد' : 'الجديد منذ آخر سحب';
  if (!r) return fresh;
  switch (r.kind) {
    case 'new': return fresh;
    case 'last_days': return daysLabel(r.days);
    case 'between': return `\u2066${r.from}\u2069 ← \u2066${r.to}\u2069`;
    case 'all': return 'كل الرسائل';
  }
}

export const holdStatus = { pending_echeck: 'eCheck معلّق', on_hold: 'محجوز' } as const;
export const holdHint = {
  pending_echeck: 'لا يُعتمد حتى تصل رسالة اكتمال الـ eCheck',
  on_hold: 'PayPal يحجز هذا المبلغ مؤقتاً',
} as const;

// ---- the Excel ledger (docs/PLAN-excel-ledger.md §7)
export const ledgerKind: Record<LedgerKind, string> = { transfer: 'حوالة', payout: 'دفعة', sent: 'معاملة إرسال', carried: 'رصيد مُرحّل' };
export const ledgerStatus: Record<LedgerStatus, string> = { completed: 'مكتملة', pending: 'قيد الانتظار', failed: 'فشل', refunded: 'مرجعة' };
export const ledgerMatch: Record<LedgerMatch, string> = { matched: 'مطابق', unmatched: 'غير مطابق', unreviewed: 'غير مراجع' };

export const ledgerText = {
  title: 'دفتر Excel',
  mine: 'ملفي',
  inLedger: 'في الدفتر',
  notInLedger: 'لم تُرسل إلى الدفتر',
  send: 'إرسال إلى Excel',
  linked: 'رُبط الدفتر',
  created: 'أُنشئ الدفتر',
  locked: 'الملف مفتوح في Excel. أغلقه ثم أعد المحاولة؛ لم يُكتب شيء.',
  changed: 'الملف تغيّر في Excel — حُدّثت الصفحة',
  cols: {
    seq: '#', date: 'التاريخ', name: 'الاسم', kind: 'نوع الحركة', status: 'الحالة', full: 'المبلغ الكامل', value: 'قيمة التحويل',
    commission: 'العمولة', net: 'الصافي', balance: 'الرصيد', match: 'المطابقة', notes: 'ملاحظات', paypal: 'رقم المعاملة', method: 'طريقة الدفع', network: 'الشبكة',
  },
};

/** "صف واحد" / "صفان" / "3 صفوف" / "11 صفاً" */
export function rowsLabel(n: number): string {
  if (n === 1) return 'صف واحد';
  if (n === 2) return 'صفان';
  return n >= 3 && n <= 10 ? `${n} صفوف` : `${n} صفاً`;
}
