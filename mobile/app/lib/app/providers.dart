// Providers the screens read. The services are the real ones from each feature
// (ledger, mail, update); UI tests override them with test/ui/fakes.dart.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../core/dates.dart';
import '../data/backup.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../l10n/strings_ar.dart';
import '../ledger/documents.dart';
import '../ledger/ledger.dart';
import '../ledger/providers.dart';
import '../update/github_updates.dart' show autoCheckKey;
import '../update/update.dart';
import '../update/update_providers.dart';
import 'rows.dart';

export '../data/providers.dart' show databaseProvider;
export '../ledger/providers.dart' show ledgerWriterProvider;
export '../mail/providers.dart'
    show mailPullerProvider, mailboxesProvider, mailboxServiceProvider;
export '../update/github_updates.dart' show autoCheckKey;
export '../update/update_providers.dart' show updateServiceProvider;

/// Opening, sharing and picking ledger files through the Storage Access Framework.
abstract interface class FileAccess {
  /// The owner picks an existing `.xlsx`; null if cancelled.
  Future<({Uri uri, String displayPath})?> pickExisting();
  Future<void> share(Uri file);
  Future<void> open(Uri file);

  /// The owner picks where to save a new file; null if cancelled.
  Future<Uri?> saveAs(String name, String mime);

  /// The owner picks any file (a database backup); null if cancelled.
  Future<Uri?> pickAny();
}

/// [FileAccess] on the SAF channel in MainActivity.kt.
class SafFileAccess implements FileAccess {
  const SafFileAccess(this.store);
  final DocumentStore store;
  static const _ch = MethodChannel('ppfeez/saf');

  @override
  Future<({Uri uri, String displayPath})?> pickExisting() async {
    final uri = await store.pickExisting();
    if (uri == null) return null;
    return (uri: uri, displayPath: await store.displayName(uri) ?? '$uri');
  }

  @override
  Future<void> share(Uri file) => _ch.invokeMethod('share', {'uri': '$file'});

  @override
  Future<void> open(Uri file) => _ch.invokeMethod('open', {'uri': '$file'});

  @override
  Future<Uri?> saveAs(String name, String mime) async {
    final s = await _ch.invokeMethod<String>('create', {
      'name': name,
      'mime': mime,
    });
    return s == null ? null : Uri.parse(s);
  }

  @override
  Future<Uri?> pickAny() async {
    final s = await _ch.invokeMethod<String>('pick', {'any': true});
    return s == null ? null : Uri.parse(s);
  }
}

final appVersionProvider = FutureProvider<String>(
  (_) async => (await PackageInfo.fromPlatform()).version,
);

final fileAccessProvider = Provider<FileAccess>(
  (ref) => SafFileAccess(ref.watch(documentStoreProvider)),
);

/// A transaction and the titles of the files it was sent to.
class TxnView {
  const TxnView(this.txn, this.files);
  final Transaction txn;
  final List<String> files;
  bool get sent => files.isNotEmpty;
  bool get needsNet => txn.netUsdMinor == null;
}

final txnViewsProvider = StreamProvider<List<TxnView>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT t.*, (SELECT group_concat(f.title, char(10)) FROM file_items i '
        'JOIN ledger_files f ON f.id = i.file_id '
        "WHERE i.item_kind = 'txn' AND i.item_id = t.id) AS files "
        'FROM transactions t ORDER BY t.received_at DESC',
        readsFrom: {db.transactions, db.fileItems, db.ledgerFiles},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            TxnView(
              db.transactions.map(r.data),
              r.readNullable<String>('files')?.split('\n') ?? const [],
            ),
        ],
      );
});

final filesProvider = StreamProvider<List<LedgerFile>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.ledgerFiles)..orderBy([
        (f) => OrderingTerm.desc(f.isDefault),
        (f) => OrderingTerm.asc(f.title),
      ]))
      .watch();
});

final customersProvider = StreamProvider<List<Customer>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.customers,
  )..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();
});

final settingProvider = StreamProvider.family<String?, String>((ref, key) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.settings,
  )..where((s) => s.key.equals(key))).watchSingleOrNull().map((s) => s?.value);
});

/// Sheets, rate and summary of one file, read through the ledger engine.
final fileInfoProvider = FutureProvider.family<LedgerFileInfo, String>(
  (ref, uri) => ref.watch(ledgerWriterProvider).inspect(Uri.parse(uri)),
);

/// Remaining per sheet currency over all files. Column E is USD in every sheet,
/// so every value here is in USD.
final totalsProvider = FutureProvider<Map<String, int>>((ref) async {
  final files = await ref.watch(filesProvider.future);
  final totals = <String, int>{};
  for (final f in files) {
    final info = await ref.watch(fileInfoProvider(f.uri).future);
    for (final s in info.sheets) {
      totals[s.currency] = (totals[s.currency] ?? 0) + s.summary.remaining;
    }
  }
  return totals;
});

/// One row the app wrote into a file (for the file page chart and list).
class WrittenItem {
  const WrittenItem(
    this.kind,
    this.name,
    this.amountUsd,
    this.sentAt,
    this.seq,
    this.sheet,
  );
  final String kind, name, sheet;
  final int amountUsd, seq;
  final DateTime sentAt;
}

final fileItemsProvider = StreamProvider.family<List<WrittenItem>, int>((
  ref,
  fileId,
) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT i.item_kind, i.seq_number, i.sent_at, i.sheet_name, '
        "COALESCE(t.sender_name, 'payment') AS name, "
        'COALESCE(t.net_usd_minor, p.amount_minor, 0) AS amount '
        'FROM file_items i '
        "LEFT JOIN transactions t ON i.item_kind = 'txn' AND t.id = i.item_id "
        "LEFT JOIN payments p ON i.item_kind = 'payment' AND p.id = i.item_id "
        'WHERE i.file_id = ? ORDER BY i.sent_at DESC, i.seq_number DESC',
        variables: [Variable.withInt(fileId)],
        readsFrom: {db.fileItems, db.transactions, db.payments},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            WrittenItem(
              r.read<String>('item_kind'),
              r.read<String>('name'),
              r.read<int>('amount'),
              DateTime.parse(r.read<String>('sent_at')).toLocal(),
              r.read<int>('seq_number'),
              r.read<String>('sheet_name'),
            ),
        ],
      );
});

/// Checked once per launch unless the owner turned auto-check off.
final updateProvider = FutureProvider<ReleaseInfo?>((ref) async {
  final auto = await ref.watch(settingProvider(autoCheckKey).future);
  if (auto == '0') return null;
  return ref.watch(updateServiceProvider).checkForUpdate();
});

final actionsProvider = Provider((ref) => AppActions(ref));

/// Every write the screens make: database first, ledger file through [LedgerWriter].
class AppActions {
  AppActions(this.ref);
  final Ref ref;
  AppDatabase get _db => ref.read(databaseProvider);
  LedgerWriter get _writer => ref.read(ledgerWriterProvider);

  Future<String?> setting(String key) async => (await (_db.select(
    _db.settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setSetting(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  /// Rows that can go, what the engine says about them, and how many still need their net.
  Future<({SendPreview preview, int needsNet})> previewSend(
    LedgerFile file,
    List<Transaction> txns,
  ) async {
    final rawIds = txns.map((t) => t.rawEmailId).nonNulls.toList();
    final gm = {
      for (final r in await (_db.select(
        _db.rawEmails,
      )..where((r) => r.id.isIn(rawIds))).get())
        r.id: r.gmMsgid,
    };
    final rows = [
      for (final t in txns) rowFromTxn(t, messageId: gm[t.rawEmailId]),
    ].nonNulls.toList();
    final preview = await _writer.preview(Uri.parse(file.uri), rows);
    return (preview: preview, needsNet: txns.length - rows.length);
  }

  /// Appends [rows] and records them in `file_items`. Returns how many were written.
  Future<int> append(LedgerFile file, List<LedgerRow> rows) async {
    if (rows.isEmpty) return 0;
    final result = await _writer.append(Uri.parse(file.uri), rows);
    final now = nowIso();
    await _db.transaction(() async {
      for (final w in result.written) {
        await _db
            .into(_db.fileItems)
            .insertOnConflictUpdate(
              FileItemsCompanion.insert(
                fileId: file.id,
                sheetName: w.sheetName,
                itemKind: w.row.sourceKind,
                itemId: w.row.sourceId,
                rowNumber: w.rowNumber,
                seqNumber: w.seqNumber,
                sentAt: now,
              ),
            );
      }
      await (_db.update(_db.ledgerFiles)..where((f) => f.id.equals(file.id)))
          .write(LedgerFilesCompanion(lastWrittenAt: Value(now)));
    });
    ref.invalidate(fileInfoProvider(file.uri));
    return result.written.length;
  }

  /// Commission rate of one sheet (cell M1).
  Future<void> setRate(LedgerFile file, String sheet, int bps) async {
    await _writer.setCommission(Uri.parse(file.uri), sheet, bps);
    ref.invalidate(fileInfoProvider(file.uri));
  }

  Future<void> recordPayment({
    required LedgerFile file,
    required String sheet,
    required String currency,
    required int amountMinor,
    required DateTime paidAt,
    String? method,
    String? network,
    String? txId,
    String? wallet,
    String? note,
  }) async {
    final id = await _db
        .into(_db.payments)
        .insert(
          PaymentsCompanion.insert(
            fileId: file.id,
            sheetName: sheet,
            amountMinor: amountMinor,
            currency: currency,
            paidAt: paidAt.toUtc().toIso8601String(),
            method: Value(method),
            network: Value(network),
            txId: Value(txId),
            wallet: Value(wallet),
            note: Value(note),
            createdAt: nowIso(),
          ),
        );
    final p = await (_db.select(
      _db.payments,
    )..where((x) => x.id.equals(id))).getSingle();
    // The payment exists only if its row is in the file: otherwise a retry would
    // leave a second payment in the history.
    var written = 0;
    try {
      written = await append(file, [rowFromPayment(p)]);
    } finally {
      if (written == 0) {
        await (_db.delete(_db.payments)..where((x) => x.id.equals(id))).go();
      }
    }
    if (written == 0) {
      throw const LedgerException('write_failed', S.ledgerWriteFailed);
    }
  }

  Future<Payment?> lastPayment(int fileId) =>
      (_db.select(_db.payments)
            ..where((p) => p.fileId.equals(fileId))
            ..orderBy([(p) => OrderingTerm.desc(p.id)])
            ..limit(1))
          .getSingleOrNull();

  /// The owner enters the net as in their PayPal balance, or the fee (USD only).
  Future<void> setNet(Transaction t, {int? netUsd, int? fee}) {
    final usd = t.currency == 'USD';
    final net = netUsd ?? (usd && fee != null ? t.grossMinor - fee : null);
    return (_db.update(
      _db.transactions,
    )..where((x) => x.id.equals(t.id))).write(
      TransactionsCompanion(
        netUsdMinor: Value(net),
        netMinor: usd ? Value(net) : const Value.absent(),
        feeMinor: usd && net != null
            ? Value(t.grossMinor - net)
            : const Value.absent(),
      ),
    );
  }

  Future<void> updateTxn(Transaction t, {int? customerId, String? note}) =>
      (_db.update(_db.transactions)..where((x) => x.id.equals(t.id))).write(
        TransactionsCompanion(customerId: Value(customerId), note: Value(note)),
      );

  Future<LedgerFile> _file(int id) =>
      (_db.select(_db.ledgerFiles)..where((f) => f.id.equals(id))).getSingle();

  /// Inserts a file; the first one becomes the default.
  Future<LedgerFile> addFile(
    Uri uri,
    String displayPath,
    String title, {
    int? customerId,
  }) async {
    final hasDefault = await (_db.select(
      _db.ledgerFiles,
    )..where((f) => f.isDefault.equals(true))).get();
    final id = await _db
        .into(_db.ledgerFiles)
        .insert(
          LedgerFilesCompanion.insert(
            title: title,
            uri: uri.toString(),
            displayPath: displayPath,
            customerId: Value(customerId),
            isDefault: Value(hasDefault.isEmpty),
          ),
        );
    return _file(id);
  }

  Future<LedgerFile?> pickExistingFile({int? customerId}) async {
    final picked = await ref.read(fileAccessProvider).pickExisting();
    if (picked == null) return null;
    final name = picked.displayPath.split('/').last.replaceAll('.xlsx', '');
    return addFile(
      picked.uri,
      picked.displayPath,
      name,
      customerId: customerId,
    );
  }

  Future<LedgerFile> createFile(String title, {int? customerId}) async {
    final uri = await _writer.createFromTemplate(title);
    return addFile(uri, '$title.xlsx', title, customerId: customerId);
  }

  /// Saves a copy of the database where the owner picks. False if cancelled.
  Future<bool> exportBackup() async {
    final uri = await ref
        .read(fileAccessProvider)
        .saveAs(
          'ppfeez-${nowIso().substring(0, 10)}.sqlite',
          'application/octet-stream',
        );
    if (uri == null) return false;
    final tmp = await _tempFile('export.sqlite');
    try {
      await exportDatabase(_db, tmp.path);
      await ref.read(documentStoreProvider).write(uri, await tmp.readAsBytes());
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
    return true;
  }

  /// Replaces all data with a backup the owner picks. False if cancelled;
  /// throws [BackupException] for a file that is not a backup.
  Future<bool> importBackup() async {
    final uri = await ref.read(fileAccessProvider).pickAny();
    if (uri == null) return false;
    final tmp = await _tempFile('import.sqlite');
    try {
      await tmp.writeAsBytes(await ref.read(documentStoreProvider).read(uri));
      await importDatabase(_db, tmp.path);
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
    return true;
  }

  Future<File> _tempFile(String name) async =>
      File('${(await getTemporaryDirectory()).path}/$name');

  Future<void> setDefault(int fileId) => _db.transaction(() async {
    await _db
        .update(_db.ledgerFiles)
        .write(const LedgerFilesCompanion(isDefault: Value(false)));
    await (_db.update(_db.ledgerFiles)..where((f) => f.id.equals(fileId)))
        .write(const LedgerFilesCompanion(isDefault: Value(true)));
  });

  Future<int> addCustomer(String name, String? phone) => _db
      .into(_db.customers)
      .insert(
        CustomersCompanion.insert(
          name: name,
          phone: Value(phone),
          createdAt: nowIso(),
        ),
      );

  Future<void> linkFile(int customerId, int fileId) =>
      _db.transaction(() async {
        await (_db.update(_db.customers)..where((c) => c.id.equals(customerId)))
            .write(CustomersCompanion(defaultFileId: Value(fileId)));
        await (_db.update(_db.ledgerFiles)..where((f) => f.id.equals(fileId)))
            .write(LedgerFilesCompanion(customerId: Value(customerId)));
      });
}
