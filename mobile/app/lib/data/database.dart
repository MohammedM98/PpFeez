// Local SQLite database (SPEC §4). It lives only on the phone, inside the app's
// private storage. Amounts are integer minor units; times are UTC ISO-8601 text.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Gmail accounts. The app password is in secure storage under
/// `ppfeez:mailbox:{id}`, never in this table.
class Mailboxes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get label => text()();
  TextColumn get email => text()();
  TextColumn get imapHost => text().withDefault(const Constant('imap.gmail.com'))();
  IntColumn get port => integer().withDefault(const Constant(993))();
  TextColumn get folder => text().withDefault(const Constant('[Gmail]/All Mail'))();
  IntColumn get lastUid => integer().nullable()();
  IntColumn get uidValidity => integer().nullable()();
  TextColumn get lastPullAt => text().nullable()();
}

class RawEmails extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mailboxId => integer().references(Mailboxes, #id)();
  IntColumn get uid => integer()();
  TextColumn get messageId => text().unique()();
  /// Gmail X-GM-MSGID as lowercase hex: the workbook's "Source message ID" column.
  TextColumn get gmMsgid => text().nullable()();
  TextColumn get fromAddr => text()();
  TextColumn get subject => text()();
  TextColumn get receivedAt => text()();
  /// parsed | ignored | failed
  TextColumn get status => text()();
  TextColumn get reason => text().nullable()();
  /// The body as plain text lines (HTML already converted; shown as text only, SPEC §11).
  TextColumn get bodyText => text().nullable()();
}

class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  IntColumn get defaultFileId => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get createdAt => text()();
}

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get paypalTxnId => text().unique()();
  /// received | sent | refund | reversal
  TextColumn get type => text()();
  /// completed | pending | failed | refunded
  TextColumn get eventStatus => text()();
  TextColumn get senderName => text()();
  TextColumn get senderEmail => text().nullable()();
  TextColumn get recipientEmail => text().nullable()();
  TextColumn get subject => text()();
  /// Status text as written in the email (workbook column "الحالة في الرسالة").
  TextColumn get messageStatus => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get currency => text()();
  IntColumn get grossMinor => integer()();
  /// Null = not known yet ("needs net" badge).
  IntColumn get feeMinor => integer().nullable()();
  /// PayPal net after its fee, in the transaction currency.
  IntColumn get netMinor => integer().nullable()();
  /// Net in USD for ILS/EUR sheets (column E "USD Amount"); equals netMinor for USD.
  IntColumn get netUsdMinor => integer().nullable()();
  TextColumn get receivedAt => text()();
  /// For refund/reversal emails: the original transfer's PayPal id.
  TextColumn get relatedTxnId => text().nullable()();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  IntColumn get rawEmailId => integer().nullable().references(RawEmails, #id)();
}

/// Excel ledger files the app writes to (opened through the Storage Access Framework).
class LedgerFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  /// Persistable SAF content URI.
  TextColumn get uri => text().unique()();
  TextColumn get displayPath => text()();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  TextColumn get lastWrittenAt => text().nullable()();
  /// Last summary read from the file (JSON), to show it offline without reopening.
  TextColumn get lastKnownSummary => text().nullable()();
}

/// What was written to which file: prevents duplicates and shows "sent to …".
class FileItems extends Table {
  IntColumn get fileId => integer().references(LedgerFiles, #id)();
  TextColumn get sheetName => text()();
  /// txn | payment
  TextColumn get itemKind => text()();
  IntColumn get itemId => integer()();
  IntColumn get rowNumber => integer()();
  /// The "#" written in column A.
  IntColumn get seqNumber => integer()();
  TextColumn get sentAt => text()();

  @override
  Set<Column> get primaryKey => {fileId, itemKind, itemId};
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get fileId => integer().references(LedgerFiles, #id)();
  TextColumn get sheetName => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text()();
  TextColumn get paidAt => text()();
  /// Values from the workbook's own lists (SPEC §5.1).
  TextColumn get method => text().nullable()();
  TextColumn get network => text().nullable()();
  TextColumn get txId => text().nullable()();
  TextColumn get wallet => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get createdAt => text()();
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class AuditLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get at => text()();
  TextColumn get action => text()();
  TextColumn get entity => text()();
  IntColumn get entityId => integer().nullable()();
  TextColumn get details => text().nullable()();
}

@DriftDatabase(tables: [
  Mailboxes,
  RawEmails,
  Customers,
  Transactions,
  LedgerFiles,
  FileItems,
  Payments,
  Settings,
  AuditLog,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'ppfeez'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );
}
