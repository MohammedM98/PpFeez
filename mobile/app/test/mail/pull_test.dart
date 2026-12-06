// Ported from src-tauri/crates/core/tests/pull.rs and the pull parts of paypal_types.rs,
// against a fake IMAP source that serves fixtures.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:enough_mail/enough_mail.dart' hide MailException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/data/database.dart';
import 'package:ppfeez_mobile/l10n/strings_ar.dart';
import 'package:ppfeez_mobile/mail/imap_source.dart';
import 'package:ppfeez_mobile/mail/mail.dart';
import 'package:ppfeez_mobile/mail/mailboxes.dart';
import 'package:ppfeez_mobile/mail/pull.dart';

import 'fixtures.dart';

class FakeSource implements MailSource {
  final messages = <int, Uint8List>{};
  var uidValidity = 1;
  final searches = <int?>[];
  final dateSearches = <(DateTime, DateTime)>[];
  final fetchedBatches = <List<int>>[];
  int? failOnFetchCall;
  String password = 'abcdefgh';
  Object? connectError;
  var loggedOut = 0;

  Future<MailSource> connect(
    String host,
    int port,
    String email,
    String pw,
  ) async {
    if (connectError != null) {
      throw mailError(connectError!); // as ImapMailSource.connect
    }
    if (pw != password) {
      throw const MailException('auth_failed', S.mailAuthFailed);
    }
    return this;
  }

  @override
  Future<int> folderCount() async => 7;

  @override
  Future<int> examine(String folder) async => uidValidity;

  @override
  Future<List<int>> search(
    String q, {
    int? afterUid,
    DateTime? since,
    DateTime? before,
  }) async {
    expect(q, 'FROM "paypal"');
    if (since != null) {
      dateSearches.add((since, before!));
      return (messages.keys.where((u) {
        final d = mime(messages[u]!).decodeDate()!.toUtc();
        final day = DateTime.utc(d.year, d.month, d.day);
        return !day.isBefore(since) && day.isBefore(before);
      }).toList())..sort();
    }
    searches.add(afterUid);
    return (messages.keys
          .where((u) => afterUid == null || u > afterUid)
          .toList())
      ..sort();
  }

  @override
  Future<List<MimeMessage>> fetch(List<int> uids) async {
    fetchedBatches.add(uids);
    if (fetchedBatches.length == failOnFetchCall) {
      throw const MailException('connection', S.mailConnection);
    }
    return [
      for (final u in uids)
        mime(messages[u]!)
          ..uid = u
          ..xGmMsgid = 0x1a222570b7b80000 + u,
    ];
  }

  @override
  Future<void> logout() async => loggedOut++;
}

late AppDatabase db;
late FakeSource src;
late GmailPuller puller;
late MailboxService service;
const secrets = FlutterSecureStorage();
var now = DateTime(2026, 11, 23, 12);

Future<int> addMailbox() => service.add(
  label: 'PayPal',
  email: 'Owner@Example.com',
  password: 'abcd efgh',
);

Future<List<PullProgress>> run(int mb, [PullRange range = const PullNew()]) =>
    puller.pull(mb, range).toList();

Future<int> txnCount() async => (await db.select(db.transactions).get()).length;
Future<Mailboxe> mailbox(int id) =>
    (db.select(db.mailboxes)..where((m) => m.id.equals(id))).getSingle();
Future<Transaction> txn(String paypalId) => (db.select(
  db.transactions,
)..where((t) => t.paypalTxnId.equals(paypalId))).getSingle();

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    src = FakeSource();
    now = DateTime(2026, 11, 23, 12);
    puller = GmailPuller(db, secrets, connect: src.connect, now: () => now);
    service = MailboxService(db, secrets, connect: src.connect);
  });
  tearDown(() => db.close());

  test('batches, progress and last_uid', () async {
    final mb = await addMailbox();
    for (var uid = 1; uid <= 120; uid++) {
      src.messages[uid * 2] = paymentEml(uid);
    }
    final p = await run(mb);
    expect(p.map((e) => e.fetched), [0, 50, 100, 120, 120]);
    expect(
      (p.last.done, p.last.total, p.last.newTransactions),
      (true, 120, 120),
    );
    expect(src.fetchedBatches.map((b) => b.length), [50, 50, 20]);
    final m = await mailbox(mb);
    expect(m.lastUid, 240);
    expect(m.lastPullAt, isNotNull);
    expect(await txnCount(), 120);
    expect(src.loggedOut, 1);
    expect(
      await secrets.read(key: 'ppfeez:mailbox:$mb'),
      'abcdefgh',
      reason: 'stored without spaces',
    );
  });

  test('a stored transaction has every column the workbook needs', () async {
    final mb = await addMailbox();
    src.messages[3] = fixture('payment_received_with_fee.eml');
    await run(mb);
    final t = await txn('3KL45678MN9012345');
    expect(
      (t.type, t.eventStatus, t.senderName, t.senderEmail),
      ('received', 'completed', 'Maria Rossi', 'maria.rossi@example.org'),
    );
    expect(
      (t.recipientEmail, t.currency, t.grossMinor, t.feeMinor, t.netMinor),
      ('owner@example.com', 'EUR', 5000, 205, 4795),
    );
    expect(
      t.netUsdMinor,
      isNull,
      reason: 'EUR: the owner enters the USD value',
    );
    expect(
      (t.receivedAt, t.note),
      ('2026-11-21T08:05:12Z', 'Rent share November'),
    );
    final raw = await (db.select(
      db.rawEmails,
    )..where((r) => r.id.equals(t.rawEmailId!))).getSingle();
    expect(
      (raw.uid, raw.status, raw.gmMsgid),
      (3, 'parsed', '1a222570b7b80003'),
    );
    expect(raw.bodyText, contains('Rent share November'));
  });

  test('an unverified email is stored without its body', () async {
    final mb = await addMailbox();
    src.messages[1] = fixture('dkim_fail.eml');
    src.messages[2] = fixture('payment_received_basic.eml');
    await run(mb);
    final raw = await (db.select(
      db.rawEmails,
    )..orderBy([(r) => OrderingTerm(expression: r.uid)])).get();
    expect((raw[0].status, raw[0].bodyText), ('ignored', null));
    expect(raw[1].bodyText, isNotEmpty);
  });

  test('IMAP search text', () {
    const q = 'FROM "paypal"';
    expect(searchCriteria(q, null, null, null), 'FROM "paypal"');
    expect(searchCriteria(q, 240, null, null), 'UID 241:* FROM "paypal"');
    expect(
      searchCriteria(q, null, DateTime(2026, 1, 5), DateTime(2026, 12, 31)),
      'FROM "paypal" SINCE 5-Jan-2026 BEFORE 31-Dec-2026',
    );
  });

  test('second pull is incremental without duplicates', () async {
    final mb = await addMailbox();
    src.messages
      ..[1] = fixture('payment_received_basic.eml')
      ..[2] = fixture('non_financial_login.eml')
      ..[3] = fixture('payment_missing_txn_id.eml');
    final first = (await run(mb)).last;
    expect((first.newTransactions, first.ignored, first.failed), (1, 1, 1));
    src.messages[4] = fixture('payment_received_with_fee.eml');
    final second = (await run(mb)).last;
    expect(src.searches, [null, 3]);
    expect((second.total, second.newTransactions), (1, 1));
    final third = (await run(mb)).last;
    expect((third.total, third.newTransactions), (0, 0));
    expect(await txnCount(), 2);
  });

  test('the same transaction in two emails is stored once', () async {
    final mb = await addMailbox();
    src.messages[1] = fixture('payment_received_basic.eml');
    src.messages[2] = crlf(
      String.fromCharCodes(fixture('payment_received_basic.eml'))
          .replaceAll(
            'payment-basic-001@paypal.com',
            'payment-basic-copy@paypal.com',
          )
          .codeUnits,
    );
    final r = (await run(mb)).last;
    expect((r.fetched, r.newTransactions), (2, 1));
    expect(await txnCount(), 1);
  });

  test('a UIDVALIDITY change rescans without duplicates', () async {
    final mb = await addMailbox();
    src.messages
      ..[10] = paymentEml(1)
      ..[11] = paymentEml(2);
    await run(mb);
    src
      ..uidValidity = 2
      ..messages.clear()
      ..messages[1] = paymentEml(1)
      ..messages[2] = paymentEml(2)
      ..messages[3] = paymentEml(3);
    final r = (await run(mb)).last;
    expect(src.searches.last, isNull, reason: 'full search again');
    expect((r.total, r.newTransactions), (3, 1));
    expect((await mailbox(mb)).lastUid, 3);
    expect(await txnCount(), 3);
  });

  test(
    'an error mid-run keeps the first batch, then the next pull resumes',
    () async {
      final mb = await addMailbox();
      for (var uid = 1; uid <= 120; uid++) {
        src.messages[uid] = paymentEml(uid);
      }
      src.failOnFetchCall = 2;
      await expectLater(
        run(mb),
        throwsA(
          isA<MailException>().having((e) => e.code, 'code', 'connection'),
        ),
      );
      expect(await txnCount(), 50, reason: 'first batch kept');
      expect((await mailbox(mb)).lastUid, 50);
      expect((await mailbox(mb)).lastPullAt, isNull);
      expect(src.loggedOut, 1, reason: 'logged out after the failure');
      src.failOnFetchCall = null;
      final r = (await run(mb)).last;
      expect((r.done, r.total, r.newTransactions), (true, 70, 70));
      expect(await txnCount(), 120);
    },
  );

  test('cancelling stops between batches; what was stored stays', () async {
    final mb = await addMailbox();
    for (var uid = 1; uid <= 120; uid++) {
      src.messages[uid] = paymentEml(uid);
    }
    final seen = <int>[];
    await for (final p in puller.pull(mb, const PullNew())) {
      seen.add(p.fetched);
      if (p.fetched >= 50) break;
    }
    expect(seen, [0, 50]);
    expect(src.fetchedBatches.length, 1);
    expect(await txnCount(), 50);
    expect((await mailbox(mb)).lastUid, 50);
    expect(src.loggedOut, 1);
  });

  test('offline, wrong password and a missing password', () async {
    final mb = await addMailbox();
    src.connectError = const SocketException('Failed host lookup');
    final offline = isA<MailException>().having(
      (e) => e.code,
      'code',
      'offline',
    );
    await expectLater(run(mb), throwsA(offline));
    // Through the real mapping too.
    expect(
      mailError(const SocketException('Network is unreachable')).message,
      S.mailOffline,
    );
    src.connectError = null;
    await service.setPassword(mb, 'wrong');
    await expectLater(
      run(mb),
      throwsA(
        isA<MailException>().having((e) => e.code, 'code', 'auth_failed'),
      ),
    );
    await secrets.delete(key: mailboxKey(mb));
    await expectLater(
      run(mb),
      throwsA(
        isA<MailException>().having(
          (e) => e.message,
          'message',
          S.mailNoPassword,
        ),
      ),
    );
    expect(await txnCount(), 0);
  });

  test('server errors map to Arabic messages', () {
    expect(
      mailError(
        Exception('[AUTHENTICATIONFAILED] Invalid credentials (Failure)'),
      ).code,
      'auth_failed',
    );
    expect(
      mailError(Exception('[ALERT] Your account is not enabled for IMAP use.'))
          .code,
      'imap_disabled',
    );
    expect(mailError(const HandshakeException('bad cert')).code, 'connection');
  });

  test('mailbox service: add, test, delete', () async {
    await expectLater(
      service.testConnection('owner@example.com', 'abcd efgh'),
      completes,
    );
    await expectLater(
      service.testConnection('owner@example.com', 'nope'),
      throwsA(
        isA<MailException>().having(
          (e) => e.message,
          'message',
          S.mailAuthFailed,
        ),
      ),
    );
    await expectLater(
      service.add(label: ' ', email: 'a@b.co', password: 'x'),
      throwsA(isA<MailException>()),
    );
    await expectLater(
      service.add(label: 'x', email: 'not-an-email', password: 'x'),
      throwsA(
        isA<MailException>().having(
          (e) => e.message,
          'message',
          S.mailInvalidEmail,
        ),
      ),
    );
    final mb = await addMailbox();
    expect((await mailbox(mb)).email, 'owner@example.com');
    await expectLater(
      addMailbox(),
      throwsA(isA<MailException>()),
      reason: 'same email twice',
    );
    await expectLater(service.testSaved(mb), completes);

    src.messages[1] = fixture('payment_received_basic.eml');
    await run(mb);
    await service.delete(mb);
    expect(await db.select(db.mailboxes).get(), isEmpty);
    expect(await db.select(db.rawEmails).get(), isEmpty);
    expect(
      (await txn('9AB12345CD6789012')).rawEmailId,
      isNull,
      reason: 'transactions stay',
    );
    expect(await secrets.read(key: mailboxKey(mb)), isNull);
  });

  // ----- ranges (pull.rs) -----

  Uint8List at(int n, String date) => paymentEml(n, date: date);

  test('between pulls only messages inside the dates', () async {
    final mb = await addMailbox();
    src.messages
      ..[1] = at(1, 'Fri, 30 Oct 2026 12:00:00 +0000')
      ..[2] = at(2, 'Sun, 01 Nov 2026 12:00:00 +0000')
      ..[3] = at(3, 'Thu, 05 Nov 2026 12:00:00 +0000')
      ..[4] = at(4, 'Mon, 09 Nov 2026 12:00:00 +0000')
      ..[5] = at(5, 'Wed, 11 Nov 2026 12:00:00 +0000')
      ..[6] = at(6, 'Fri, 20 Nov 2026 10:00:00 +0000');
    final r = (await run(
      mb,
      PullBetween(DateTime(2026, 11, 1), DateTime(2026, 11, 9)),
    )).last;
    expect(src.dateSearches, [
      (DateTime.utc(2026, 10, 31), DateTime.utc(2026, 11, 11)),
    ], reason: 'widened by a day');
    expect(
      (r.newTransactions, r.fetched, r.total),
      (3, 3, 3),
      reason: 'out-of-range not counted',
    );
    final names =
        (await db.select(db.transactions).get())
            .map((t) => t.senderName)
            .toList()
          ..sort();
    expect(names, ['Customer 2', 'Customer 3', 'Customer 4']);
    expect(
      (await db.select(db.rawEmails).get()).length,
      3,
      reason: 'out-of-range not stored',
    );
    // The same range again adds nothing.
    final again = (await run(
      mb,
      PullBetween(DateTime(2026, 11, 1), DateTime(2026, 11, 9)),
    )).last;
    expect((again.newTransactions, again.fetched), (0, 3));
    // An old range sets last_uid to the highest UID it fetched; "new" continues after it.
    expect((await mailbox(mb)).lastUid, 4);
    src.messages[7] = at(7, 'Sun, 22 Nov 2026 10:00:00 +0000');
    final r2 = (await run(mb)).last;
    expect(src.searches.last, 4);
    expect(r2.newTransactions, 3, reason: '5, 6 and the new 7');
    expect((await mailbox(mb)).lastUid, 7);
    await run(mb, PullBetween(DateTime(2026, 10, 1), DateTime(2026, 11, 3)));
    expect((await mailbox(mb)).lastUid, 7, reason: 'never moves back');
    expect(await txnCount(), 7, reason: 'the wider range also picked up 1');
  });

  test('last N days is today minus N plus one; all = full search', () async {
    final mb = await addMailbox();
    src.messages
      ..[1] = at(1, 'Sun, 15 Nov 2026 12:00:00 +0000')
      ..[2] = at(2, 'Tue, 17 Nov 2026 12:00:00 +0000')
      ..[3] = at(3, 'Mon, 23 Nov 2026 08:00:00 +0000');
    final r = (await run(mb, const PullLastDays(7))).last;
    expect(src.dateSearches.single.$1, DateTime.utc(2026, 11, 16));
    expect(r.newTransactions, 2);
    final a = (await run(mb, const PullAll())).last;
    expect(src.searches.last, isNull);
    expect((a.newTransactions, a.fetched), (1, 3));
  });

  test('invalid ranges are rejected before connecting', () async {
    final mb = await addMailbox();
    for (final bad in [
      PullBetween(DateTime(2026, 11, 10), DateTime(2026, 11, 1)),
      PullBetween(DateTime(2026, 11, 1), DateTime(2026, 11, 24)), // tomorrow
      const PullLastDays(0),
      const PullLastDays(3651),
    ]) {
      await expectLater(
        run(mb, bad),
        throwsA(
          isA<MailException>().having((e) => e.code, 'code', 'invalid_range'),
        ),
      );
    }
    expect(src.loggedOut, 0);
    await expectLater(
      run(mb, PullBetween(DateTime(2026, 11, 23), DateTime(2026, 11, 23))),
      completes,
    );
  });

  // ----- event updates (paypal_types.rs) and mobile kinds -----

  test('eCheck pending, then cleared, updates the same transaction', () async {
    final mb = await addMailbox();
    src.messages[1] = fixture('en_echeck_pending.eml');
    await run(mb);
    expect((await txn('1EN00000000000006')).eventStatus, 'pending');
    src.messages[2] = fixture('en_echeck_cleared.eml');
    final r = (await run(mb)).last;
    expect(r.newTransactions, 0);
    expect((await txn('1EN00000000000006')).eventStatus, 'completed');
    expect(await txnCount(), 1);
  });

  test(
    'on hold: never creates a transaction, makes an existing one pending',
    () async {
      final mb = await addMailbox();
      src.messages[1] = fixture('he_on_hold.eml');
      final r = (await run(mb)).last;
      expect((r.newTransactions, r.ignored), (0, 1));
      expect((await db.select(db.rawEmails).getSingle()).reason, 'hold_notice');
      expect(await txnCount(), 0);
      // Payment, then a hold notice for the same id (new Message-ID, new mailbox state).
      await db.delete(db.rawEmails).go();
      src.messages
        ..clear()
        ..[2] = fixture('he_friends.eml')
        ..[3] = fixture('he_on_hold.eml');
      await run(mb, const PullAll());
      expect((await txn('1HE00000000000001')).eventStatus, 'pending');
      expect(await txnCount(), 1);
    },
  );

  test('sent, refund and unknown PayPal domains', () async {
    final mb = await addMailbox();
    src.messages
      ..[1] = fixture('payment_sent_ignored.eml')
      ..[2] = fixture('refund_sent_partial.eml')
      ..[3] = fixture('tr_goods.eml');
    final r = (await run(mb)).last;
    expect((r.newTransactions, r.ignored), (2, 1));
    final sent = await txn('4SENT234567890123');
    expect(
      (sent.type, sent.senderName, sent.grossMinor, sent.subject),
      (
        'sent',
        'Example Shop',
        2000,
        r'You sent a payment of $20.00 USD to Example Shop',
      ),
    );
    final refund = await txn('7RF98765QP4321098');
    expect((refund.type, refund.relatedTxnId), ('refund', '9AB12345CD6789012'));
    final tr = await (db.select(
      db.rawEmails,
    )..where((x) => x.uid.equals(3))).getSingle();
    expect((tr.status, tr.reason), ('ignored', 'unknown_paypal_domain'));
    // Once the owner trusts the domain, new mail from it is accepted.
    await db
        .into(db.settings)
        .insert(
          SettingsCompanion.insert(
            key: extraDomainsKey,
            value: 'paypal.com.tr',
          ),
        );
    src.messages[4] = fixture('tr_request.eml');
    expect((await run(mb)).last.newTransactions, 1);
  });
}
