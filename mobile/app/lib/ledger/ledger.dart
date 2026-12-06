// Contract between the app and the Excel engine (SPEC §3, §5, §6). Session 4
// implements [LedgerWriter]; the UI and the database only use these types.

/// Column J values, exactly as in the workbook's own list.
enum LedgerStatus {
  completed('مكتملة'),
  pending('قيد الانتظار'),
  failed('فشل'),
  refunded('مرجعة'),
  payment('دفعة'),
  sent('معاملة إرسال'),
  carriedBalance('رصيد مُرحّل');

  const LedgerStatus(this.label);
  final String label;
}

/// One row to write into a currency sheet. Amounts are minor units.
/// Only the columns the app writes (SPEC §5.1); F, G, H stay the workbook's formulas.
class LedgerRow {
  const LedgerRow({
    required this.sheetCurrency,
    required this.date,
    required this.name,
    required this.amountUsdMinor,
    required this.status,
    required this.sourceKind,
    required this.sourceId,
    this.grossMinor,
    this.matched = 'مطابق',
    this.note,
    this.description,
    this.txnId,
    this.transferKey,
    this.senderEmail,
    this.recipientEmail,
    this.paypalCurrency,
    this.messageId,
    this.messageStatus,
    this.method,
    this.network,
    this.payTxId,
    this.wallet,
  });

  /// USD | ILS | EUR: picks the sheet.
  final String sheetCurrency;
  final DateTime date; // B
  final String name; // C
  final int? grossMinor; // D, in the sheet currency (negative for "sent")
  final int amountUsdMinor; // E
  final LedgerStatus status; // J
  final String matched; // K
  final String? note; // L
  final String? description; // M
  final String? txnId; // N
  final String? transferKey; // O
  final String? senderEmail; // P
  final String? recipientEmail; // Q
  final String? paypalCurrency; // R
  final String? messageId; // S
  final String? messageStatus; // T
  final String? method, network, payTxId, wallet; // payment rows only

  /// `txn` or `payment`, and its id: recorded in `file_items`.
  final String sourceKind;
  final int sourceId;
}

/// The eight header numbers of one sheet (SPEC §5.2), in minor units.
class SheetSummary {
  const SheetSummary({
    required this.grossBeforeCommission,
    required this.commission,
    required this.netAfterCommission,
    required this.paymentsPaid,
    required this.paymentsCount,
    required this.sentTotal,
    required this.remaining,
    required this.transfersCount,
  });
  final int grossBeforeCommission, commission, netAfterCommission;
  final int paymentsPaid, paymentsCount, sentTotal, remaining, transfersCount;
}

class SheetInfo {
  const SheetInfo({
    required this.name,
    required this.currency,
    required this.commissionBps,
    required this.lastDataRow,
    required this.nextNumber,
    required this.freeRows,
    required this.summary,
  });
  final String name;
  final String currency;
  final int commissionBps; // from M1
  final int lastDataRow;
  final int nextNumber; // next "#" in column A
  final int freeRows; // prepared rows left before the totals block
  final SheetSummary summary;
}

/// [SheetInfo.freeRows] at or below this: warn "the file is nearly full" (SPEC §6.5).
const nearlyFullRows = 20;

class LedgerFileInfo {
  const LedgerFileInfo(this.sheets);
  final List<SheetInfo> sheets;
}

class SendPreview {
  const SendPreview({
    required this.toAdd,
    required this.alreadyInFile,
    required this.rejected,
  });
  final List<LedgerRow> toAdd;
  final List<LedgerRow> alreadyInFile;

  /// Row → reason shown to the owner (no sheet for its currency, file full, …).
  final Map<LedgerRow, String> rejected;
}

class WrittenRow {
  const WrittenRow(this.row, this.sheetName, this.rowNumber, this.seqNumber);
  final LedgerRow row;
  final String sheetName;
  final int rowNumber;
  final int seqNumber;
}

class SendResult {
  const SendResult(this.written);
  final List<WrittenRow> written;
}

/// Thrown when the file cannot be understood or written; the file is left untouched.
class LedgerException implements Exception {
  const LedgerException(this.code, this.message);

  /// ledger_layout | file_full | file_unreadable | write_failed | cancelled
  final String code;

  /// Arabic, ready to show.
  final String message;
  @override
  String toString() => 'LedgerException($code): $message';
}

abstract interface class LedgerWriter {
  /// Reads sheets, columns, commission rate, free rows and the summary.
  Future<LedgerFileInfo> inspect(Uri file);

  /// Which rows would be added, which are already in the file, which cannot be.
  Future<SendPreview> preview(Uri file, List<LedgerRow> rows);

  /// Writes atomically (backup, temp file, self-check, replace).
  Future<SendResult> append(Uri file, List<LedgerRow> rows);

  /// A new empty ledger from the bundled template, saved where the owner picks.
  /// [carryOver] (status `رصيد مُرحّل`) becomes its first row, e.g. the remaining
  /// balance of a full file.
  Future<Uri> createFromTemplate(
    String title, {
    int? commissionBps,
    LedgerRow? carryOver,
  });

  /// Sets the commission rate (cell M1) of one sheet, written like [append].
  Future<void> setCommission(Uri file, String sheet, int bps);
}
