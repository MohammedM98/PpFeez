// Keyword tables per language (ported from src-tauri/.../paypal/lang). Logic lives in
// parsers.dart; adding a language means adding a table here (and fixtures). Subject
// phrases are matched lowercase, as substrings; labels at the start of a text line.
// The Hebrew, Arabic and Turkish tables are best knowledge until real emails arrive;
// the generic parser catches what they miss.

part 'lang/ar.dart';
part 'lang/en.dart';
part 'lang/he.dart';
part 'lang/tr.dart';

class Lang {
  const Lang({
    required this.code,
    required this.paymentSubjects,
    required this.sentSubjects,
    required this.notIncomeSubjects,
    required this.echeckWords,
    required this.pendingWords,
    required this.clearedWords,
    required this.onHoldSubjects,
    required this.refundSubjects,
    required this.refundReceivedSubjects,
    required this.reversalSubjects,
    required this.nonTransactional,
    required this.moneyCues,
    required this.txnId,
    required this.gross,
    required this.fee,
    required this.net,
    required this.date,
    required this.payerName,
    required this.payerEmail,
    required this.note,
    required this.originalId,
    required this.refundId,
    required this.refundAmount,
    required this.refundTo,
    required this.caseId,
    required this.reversalId,
    required this.reversalAmount,
    required this.buyer,
    required this.reason,
    required this.sentYou,
    required this.subjectFrom,
    required this.sentTo,
    required this.status,
  });

  final String code;
  // ----- subjects (lowercase substrings) -----
  final List<String> paymentSubjects;

  /// Money the owner sent (mobile: a `sent` transaction, the workbook's "معاملة إرسال").
  final List<String> sentSubjects;

  /// Receipts and authorizations: not money movements.
  final List<String> notIncomeSubjects;
  final List<String> echeckWords;
  final List<String> pendingWords;
  final List<String> clearedWords;
  final List<String> onHoldSubjects;
  final List<String> refundSubjects;

  /// A refund the owner received (a purchase refunded): not customer money.
  final List<String> refundReceivedSubjects;
  final List<String> reversalSubjects;
  final List<String> nonTransactional;

  /// Words that suggest money moved (an unknown email with them is a failure, not noise).
  final List<String> moneyCues;
  // ----- labels (start of a line) -----
  final List<String> txnId, gross, fee, net, date, payerName, payerEmail;

  /// Notes; labels ending with a "from" word take the text after the next `:`.
  final List<String> note;
  final List<String> originalId, refundId, refundAmount, refundTo;
  final List<String> caseId, reversalId, reversalAmount, buyer, reason;

  /// Status line as written in the email (workbook column "الحالة في الرسالة").
  final List<String> status;
  // ----- sentence patterns (named groups `name` and optionally `amount`) -----
  final List<String> sentYou;

  /// "… from {name}" at the end of a subject.
  final List<String> subjectFrom;

  /// "… to {name}" in a sent-payment subject: the payee.
  final List<String> sentTo;
}

const allLangs = [en, he, ar, tr];
