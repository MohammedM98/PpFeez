// Stand-ins for the UI tests: an in-memory database and services that never touch
// the network or the phone's files. Demo data is invented.
import 'package:clock/clock.dart';

import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:ppfeez_mobile/app/lock.dart';
import 'package:ppfeez_mobile/app/providers.dart';
import 'package:ppfeez_mobile/app/rows.dart';
import 'package:ppfeez_mobile/core/money.dart';
import 'package:ppfeez_mobile/data/database.dart';
import 'package:ppfeez_mobile/ledger/ledger.dart';
import 'package:ppfeez_mobile/mail/mail.dart';
import 'package:ppfeez_mobile/update/update.dart';

/// Overrides for a demo app on an in-memory database.
List<Override> fakeOverrides({LedgerWriter? writer, Authenticator? auth}) {
  final db = AppDatabase(NativeDatabase.memory());
  return [
    databaseProvider.overrideWithValue(db),
    ledgerWriterProvider.overrideWithValue(writer ?? FakeLedgerWriter()),
    mailPullerProvider.overrideWithValue(FakeMailPuller(db)),
    updateServiceProvider.overrideWithValue(FakeUpdateService()),
    authenticatorProvider.overrideWithValue(auth ?? FakeAuthenticator()),
    appVersionProvider.overrideWithValue(const AsyncData('1.0.0')),
    fileAccessProvider.overrideWithValue(FakeFileAccess()),
  ];
}

const _sheets = {
  'USD': 'PayPal Transfers',
  'ILS': 'حوالات شيكل ₪',
  'EUR': 'حوالات يورو €',
};

/// Keeps written rows in memory and computes the summary like the workbook (SPEC §5.2).
class FakeLedgerWriter implements LedgerWriter {
  final _rows = <String, List<LedgerRow>>{};
  static const _bps = 300;

  @override
  Future<LedgerFileInfo> inspect(Uri file) async {
    final rows = _rows[file.toString()] ?? const [];
    return LedgerFileInfo([
      for (final e in _sheets.entries)
        SheetInfo(
          name: e.value,
          currency: e.key,
          commissionBps: _bps,
          lastDataRow: 3 + rows.where((r) => r.sheetCurrency == e.key).length,
          nextNumber: 1 + rows.where((r) => r.sheetCurrency == e.key).length,
          freeRows: 399 - rows.where((r) => r.sheetCurrency == e.key).length,
          summary: summarize(rows.where((r) => r.sheetCurrency == e.key), _bps),
        ),
    ]);
  }

  @override
  Future<SendPreview> preview(Uri file, List<LedgerRow> rows) async {
    final have = {
      for (final r in _rows[file.toString()] ?? <LedgerRow>[]) r.txnId,
    };
    final toAdd = <LedgerRow>[], already = <LedgerRow>[];
    final rejected = <LedgerRow, String>{};
    for (final r in rows) {
      if (!_sheets.containsKey(r.sheetCurrency)) {
        rejected[r] = 'لا توجد ورقة لهذه العملة في الملف';
      } else if (r.txnId != null && have.contains(r.txnId)) {
        already.add(r);
      } else {
        toAdd.add(r);
      }
    }
    return SendPreview(
      toAdd: toAdd,
      alreadyInFile: already,
      rejected: rejected,
    );
  }

  @override
  Future<SendResult> append(Uri file, List<LedgerRow> rows) async {
    final p = await preview(file, rows);
    final list = _rows.putIfAbsent(file.toString(), () => []);
    final sorted = [...p.toAdd]..sort((a, b) => a.date.compareTo(b.date));
    final written = <WrittenRow>[];
    for (final r in sorted) {
      list.add(r);
      final n = list.where((x) => x.sheetCurrency == r.sheetCurrency).length;
      written.add(WrittenRow(r, _sheets[r.sheetCurrency]!, 3 + n, n));
    }
    return SendResult(written);
  }

  final rates = <String, int>{};

  @override
  Future<void> setCommission(Uri file, String sheet, int bps) async =>
      rates['$file|$sheet'] = bps;

  @override
  Future<Uri> createFromTemplate(
    String title, {
    int? commissionBps,
    LedgerRow? carryOver,
  }) async => Uri.parse('content://demo/${Uri.encodeComponent(title)}.xlsx');
}

/// The workbook's totals block (SPEC §5.2), commission once on the sum.
SheetSummary summarize(Iterable<LedgerRow> rows, int bps) {
  var completed = 0,
      refunded = 0,
      paid = 0,
      payCount = 0,
      sent = 0,
      carry = 0,
      count = 0;
  for (final r in rows) {
    final e = r.amountUsdMinor.abs();
    switch (r.status) {
      case LedgerStatus.completed:
        completed += r.amountUsdMinor;
        count++;
      case LedgerStatus.refunded:
        refunded += e;
      case LedgerStatus.payment:
        paid += e;
        payCount++;
      case LedgerStatus.sent:
        sent += e;
      case LedgerStatus.carriedBalance:
        carry += r.amountUsdMinor;
      case LedgerStatus.pending || LedgerStatus.failed:
        break;
    }
  }
  final commission = percentOf(completed - refunded, bps);
  final net = completed - refunded - commission;
  return SheetSummary(
    grossBeforeCommission: completed,
    commission: commission,
    netAfterCommission: net,
    paymentsPaid: paid,
    paymentsCount: payCount,
    sentTotal: sent,
    remaining: net - paid - sent + carry,
    transfersCount: count,
  );
}

class FakeMailPuller implements MailPuller {
  FakeMailPuller(this.db);
  final AppDatabase db;
  var _batch = 0;

  @override
  Stream<PullProgress> pull(int mailboxId, PullRange range) async* {
    const total = 6;
    for (var i = 1; i <= total; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      yield PullProgress(fetched: i, total: total);
    }
    _batch++;
    final now = clock.now().toUtc();
    for (var i = 0; i < 2; i++) {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              paypalTxnId: 'DEMO${_batch}PULL$i',
              type: 'received',
              eventStatus: 'completed',
              senderName: i == 0 ? 'Nour Haddad' : 'Karim Aziz',
              senderEmail: Value('demo${i + 1}@example.com'),
              recipientEmail: const Value('owner@example.com'),
              subject: "You've got money",
              currency: 'USD',
              grossMinor: 12000 + i * 3500,
              receivedAt: now
                  .subtract(Duration(minutes: i * 7))
                  .toIso8601String(),
            ),
          );
    }
    yield const PullProgress(
      fetched: total,
      total: total,
      newTransactions: 2,
      ignored: 4,
      done: true,
    );
  }
}

/// Succeeds unless [results] says otherwise (consumed one per prompt).
class FakeAuthenticator implements Authenticator {
  final results = <bool>[];
  var prompts = 0;
  var isSupported = true;
  @override
  Future<bool> supported() async => isSupported;
  @override
  Future<bool> authenticate() async {
    prompts++;
    return results.isEmpty ? true : results.removeAt(0);
  }
}

class FakeUpdateService implements UpdateService {
  @override
  Future<ReleaseInfo?> checkForUpdate() async => ReleaseInfo(
    version: '1.1.0',
    notes: '- تحسينات في السحب\n- إصلاحات',
    apkUrl: Uri.parse('https://example.com/ppfeez-1.1.0.apk'),
    sha256Url: Uri.parse('https://example.com/ppfeez-1.1.0.apk.sha256'),
  );

  @override
  Stream<double> downloadAndInstall(ReleaseInfo release) async* {
    for (var i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      yield i / 10;
    }
  }
}

class FakeFileAccess implements FileAccess {
  var _n = 0;
  @override
  Future<({Uri uri, String displayPath})?> pickExisting() async {
    _n++;
    return (
      uri: Uri.parse('content://demo/picked-$_n.xlsx'),
      displayPath: 'Download/Ledger-$_n.xlsx',
    );
  }

  @override
  Future<void> open(Uri file) async {}
  @override
  Future<Uri?> saveAs(String name, String mime) async => null;
  @override
  Future<Uri?> pickAny() async => null;
  @override
  Future<void> share(Uri file) async {}
}

/// Invented transfers, two files and a customer; some already sent.
Future<void> seedDemo(ProviderContainer c) async {
  final db = c.read(databaseProvider);
  final actions = c.read(actionsProvider);
  final t0 = clock.now().toUtc();
  await db
      .into(db.mailboxes)
      .insert(
        MailboxesCompanion.insert(
          label: 'owner@example.com',
          email: 'owner@example.com',
        ),
      );
  final customer = await actions.addCustomer('Demo Client', '+970 599 000 000');
  final main = await actions.addFile(
    Uri.parse('content://demo/December.xlsx'),
    'Documents/December.xlsx',
    'December',
  );
  final client = await actions.addFile(
    Uri.parse('content://demo/Client.xlsx'),
    'Documents/Client.xlsx',
    'Demo Client',
    customerId: customer,
  );
  await actions.linkFile(customer, client.id);

  const people = [
    ('Ahmad Saleh', 25000, 'USD', 24100),
    ('Lina Haddad', 8000, 'USD', 7690),
    ('Omar Khalil', 120000, 'ILS', 31200),
    ('Sara Mansour', 15000, 'USD', null),
    ('Yousef Daher', 5000, 'EUR', 5150),
    ('Maya Odeh', 42000, 'USD', 40500),
    ('Rami Nassar', 9900, 'USD', null),
    ('Hana Barakat', 30000, 'USD', 28950),
  ];
  final ids = <int>[];
  for (var i = 0; i < people.length; i++) {
    final (name, gross, cur, net) = people[i];
    ids.add(
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              paypalTxnId: 'DEMO${1000 + i}TXN',
              type: 'received',
              eventStatus: 'completed',
              senderName: name,
              senderEmail: Value(
                '${name.split(' ').first.toLowerCase()}@example.com',
              ),
              recipientEmail: const Value('owner@example.com'),
              subject: "You've got money",
              messageStatus: const Value('Completed'),
              currency: cur,
              grossMinor: gross,
              netMinor: Value(cur == 'USD' ? net : null),
              netUsdMinor: Value(net),
              feeMinor: Value(cur == 'USD' && net != null ? gross - net : null),
              receivedAt: t0
                  .subtract(Duration(hours: 5 + i * 19))
                  .toIso8601String(),
            ),
          ),
    );
  }
  final txns = await db.select(db.transactions).get();
  final byId = {for (final t in txns) t.id: t};
  // The four oldest go to the main file, one to the client's file.
  await actions.append(
    main,
    [for (final id in ids.sublist(4)) rowFromTxn(byId[id]!)].nonNulls.toList(),
  );
  await actions.append(client, [rowFromTxn(byId[ids[2]]!)!]);
  await actions.recordPayment(
    file: main,
    sheet: _sheets['USD']!,
    currency: 'USD',
    amountMinor: 30000,
    paidAt: t0.subtract(const Duration(days: 1)).toLocal(),
    method: 'USDT',
    network: 'TRC20 (TRX)',
  );
}
