// Builds the one shared row model (SPEC §5.2) from what the database holds.
import '../data/database.dart';
import '../ledger/ledger.dart';

/// A transfer cannot go to a file without its net (column E, SPEC §5.3).
bool needsNet(Transaction t) => t.netUsdMinor == null;

LedgerStatus statusOf(Transaction t) => switch (t.type) {
  'sent' => LedgerStatus.sent,
  'refund' || 'reversal' => LedgerStatus.refunded,
  _ => switch (t.eventStatus) {
    'pending' => LedgerStatus.pending,
    'failed' => LedgerStatus.failed,
    'refunded' => LedgerStatus.refunded,
    _ => LedgerStatus.completed,
  },
};

/// Null when the transfer still needs its net. [messageId] is the source email's
/// X-GM-MSGID (`raw_emails.gm_msgid`), workbook column "معرف الرسالة".
LedgerRow? rowFromTxn(Transaction t, {String? messageId}) {
  final net = t.netUsdMinor;
  if (net == null) return null;
  final status = statusOf(t);
  return LedgerRow(
    sheetCurrency: t.currency,
    date: DateTime.parse(t.receivedAt).toLocal(),
    name: t.senderName,
    grossMinor: status == LedgerStatus.sent
        ? -t.grossMinor.abs()
        : t.grossMinor,
    amountUsdMinor: net,
    status: status,
    note: t.note,
    description: t.subject,
    txnId: t.paypalTxnId,
    transferKey: '${t.recipientEmail ?? ''}|${t.paypalTxnId}',
    senderEmail: t.senderEmail,
    recipientEmail: t.recipientEmail,
    paypalCurrency: t.currency,
    messageId: messageId,
    messageStatus: t.messageStatus,
    sourceKind: 'txn',
    sourceId: t.id,
  );
}

LedgerRow rowFromPayment(Payment p) => LedgerRow(
  sheetCurrency: p.currency,
  date: DateTime.parse(p.paidAt).toLocal(),
  name: 'payment',
  amountUsdMinor: p.amountMinor,
  status: LedgerStatus.payment,
  note: p.note,
  method: p.method,
  network: p.network,
  payTxId: p.txId,
  wallet: p.wallet,
  sourceKind: 'payment',
  sourceId: p.id,
);

/// Payment lists from the workbook's own data validation (SPEC §5.1).
const paymentMethods = ['USDT', 'تحويل بنكي', 'نقدي', 'PayPal', 'أخرى'];
const paymentNetworks = [
  'TRC20 (TRX)',
  'BEP20 (BSC)',
  'Binance Pay',
  'ERC20',
  'بنك فلسطين',
  'بنك آخر',
];
const sheetCurrencies = ['USD', 'ILS', 'EUR'];
