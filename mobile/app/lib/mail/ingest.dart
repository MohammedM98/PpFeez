// A fetched message → a `raw_emails` row and, when it is a verified PayPal money email, a
// `transactions` row (ported from mail/ingest.rs).
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:enough_mail/enough_mail.dart' hide MailException;

import '../data/database.dart';
import '../paypal/domains.dart';
import '../paypal/paypal.dart';
import 'verify.dart';

/// `2026-11-20T22:22:01Z` (UTC, no milliseconds).
String isoUtc(DateTime d) => '${d.toUtc().toIso8601String().substring(0, 19)}Z';

/// enough_mail reads raw 8-bit (RFC 6532 UTF-8) headers as Latin-1; undo that when the
/// bytes are valid UTF-8.
String utf8Header(String s) {
  final units = s.codeUnits;
  if (!units.any((c) => c >= 0x80) || units.any((c) => c > 0xFF)) return s;
  try {
    return utf8.decode(units);
  } on FormatException {
    return s; // real Latin-1 text
  }
}

/// The fields of a message that are stored and parsed.
class StoredEmail {
  StoredEmail({
    required this.messageId,
    required this.gmMsgid,
    required this.fromAddr,
    required this.subject,
    required this.receivedAt,
    required this.authResults,
    this.bodyHtml,
    this.bodyText,
  });
  final String messageId;

  /// Gmail X-GM-MSGID in lowercase hex (workbook column "معرف الرسالة").
  final String? gmMsgid;
  final String fromAddr;
  final String subject;
  final DateTime receivedAt;

  /// Value of the top-most `Authentication-Results` header only.
  final String? authResults;
  final String? bodyHtml;
  final String? bodyText;

  /// Built on first use, so HTML from an unverified sender is never processed (SPEC §7).
  late final ParsedEmail parsed = ParsedEmail(
    subject,
    fromAddr,
    receivedAt,
    bodyHtml: bodyHtml,
    bodyText: bodyText,
  );
}

/// [fallbackId] is used when the message has no Message-ID; null when it cannot be read.
StoredEmail? extract(MimeMessage msg, String fallbackId, DateTime now) {
  try {
    final from = msg.from?.firstOrNull?.email ?? '';
    final subject = utf8Header(msg.decodeSubject() ?? '');
    final received = msg.decodeDate()?.toUtc() ?? now.toUtc();
    final id = msg.getHeaderValue('message-id')?.trim();
    return StoredEmail(
      messageId: id == null || id.isEmpty ? fallbackId : id,
      gmMsgid: msg.xGmMsgid?.toRadixString(16),
      fromAddr: from,
      subject: subject,
      receivedAt: received,
      authResults: msg
          .getHeader('authentication-results')
          ?.firstOrNull
          ?.value
          ?.trim(),
      bodyHtml: msg.decodeTextHtmlPart(),
      bodyText: msg.decodeTextPlainPart(),
    );
  } catch (_) {
    return null; // a malformed message is counted as failed, never stops the pull
  }
}

/// Verification first, then parsing: (status, reason, parser, transaction).
({
  String status,
  String? reason,
  String? parser,
  ParsedTransaction? txn,
  bool verified,
})
evaluate(StoredEmail e, DomainSet domains) {
  final verdict = verify(e.fromAddr, e.authResults, domains);
  if (verdict != Verdict.ok) {
    return (
      status: 'ignored',
      reason: verdict.reason,
      parser: null,
      txn: null,
      verified: false,
    );
  }
  return switch (parseEmail(e.parsed)) {
    Parsed(:final parser, :final txn) => (
      status: 'parsed',
      reason: txn.needsReview ? 'generic_parser' : null,
      parser: parser,
      txn: txn,
      verified: true,
    ),
    Ignored(:final reason) => (
      status: 'ignored',
      reason: reason,
      parser: null,
      txn: null,
      verified: true,
    ),
    Failed(:final reason, :final parser) => (
      status: 'failed',
      reason: reason,
      parser: parser,
      txn: null,
      verified: true,
    ),
  };
}

enum Ingested { added, duplicate, ignored, failed, alreadySeen }

/// Store one message and create or update its transaction, in one SQL transaction.
/// [recipient] is the Gmail address that received it (workbook "بريد المستلم").
Future<Ingested> ingest(
  AppDatabase db, {
  required int mailboxId,
  required String recipient,
  required int uid,
  required StoredEmail email,
  required DomainSet domains,
}) => db.transaction(() async {
  final seen = await (db.select(
    db.rawEmails,
  )..where((r) => r.messageId.equals(email.messageId))).getSingleOrNull();
  if (seen != null) return Ingested.alreadySeen;
  final r = evaluate(email, domains);
  final rawId = await db
      .into(db.rawEmails)
      .insert(
        RawEmailsCompanion.insert(
          mailboxId: mailboxId,
          uid: uid,
          messageId: email.messageId,
          gmMsgid: Value(email.gmMsgid),
          fromAddr: email.fromAddr,
          subject: email.subject,
          receivedAt: isoUtc(email.receivedAt),
          status: r.status,
          reason: Value(r.reason),
          bodyText: Value(r.verified ? email.parsed.text : null),
        ),
      );
  final t = r.txn;
  if (t == null) {
    return r.status == 'ignored' ? Ingested.ignored : Ingested.failed;
  }
  final (outcome, reason) = await _apply(db, rawId, recipient, email, t);
  if (reason != null) {
    await (db.update(db.rawEmails)..where((x) => x.id.equals(rawId))).write(
      RawEmailsCompanion(
        reason: Value(reason),
        status: outcome == Ingested.ignored
            ? const Value('ignored')
            : const Value.absent(),
      ),
    );
  }
  return outcome;
});

/// Insert the transaction, or update the existing one with the same PayPal id: a cleared
/// eCheck or a later "completed" email completes a pending one, an on-hold notice makes a
/// completed one pending. Returns the outcome and the reason to store on the raw email.
Future<(Ingested, String?)> _apply(
  AppDatabase db,
  int rawId,
  String recipient,
  StoredEmail email,
  ParsedTransaction t,
) async {
  final existing = await (db.select(
    db.transactions,
  )..where((x) => x.paypalTxnId.equals(t.paypalTxnId))).getSingleOrNull();
  Future<(Ingested, String?)> setStatus(String status, String reason) async {
    await (db.update(db.transactions)..where((x) => x.id.equals(existing!.id)))
        .write(TransactionsCompanion(eventStatus: Value(status)));
    return (Ingested.duplicate, reason);
  }

  if (existing == null) {
    if (t.event == Event.onHold) return (Ingested.ignored, 'hold_notice');
    final net = t.feeMinor == null ? null : t.grossMinor - t.feeMinor!;
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            paypalTxnId: t.paypalTxnId,
            type: t.kind.name,
            eventStatus: t.event == Event.pending ? 'pending' : 'completed',
            senderName: t.payerName ?? '',
            senderEmail: Value(t.payerEmail),
            recipientEmail: Value(recipient),
            subject: email.subject,
            messageStatus: Value(t.messageStatus),
            note: Value(t.payerNote),
            currency: t.currency,
            grossMinor: t.grossMinor,
            feeMinor: Value(t.feeMinor),
            netMinor: Value(net),
            netUsdMinor: Value(t.currency == 'USD' ? net : null),
            receivedAt: isoUtc(t.occurredAt),
            relatedTxnId: Value(t.relatedTxnId),
            rawEmailId: Value(rawId),
          ),
        );
    return (Ingested.added, null);
  }
  final completes = t.event == Event.cleared || t.event == Event.normal;
  if (existing.eventStatus == 'pending' && completes) {
    return setStatus('completed', 'cleared');
  }
  if (existing.eventStatus == 'completed' && t.event == Event.onHold) {
    return setStatus('pending', 'hold_applied');
  }
  return (Ingested.duplicate, 'duplicate_txn');
}
