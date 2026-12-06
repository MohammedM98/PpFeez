// The whole chain with the real code: Gmail pull (fake IMAP server) → database →
// AppActions → the real xlsx engine on the bundled template → the workbook's summary.
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/app/providers.dart';
import 'package:ppfeez_mobile/data/database.dart';
import 'package:ppfeez_mobile/ledger/documents.dart';
import 'package:ppfeez_mobile/ledger/xlsx_ledger_writer.dart';
import 'package:ppfeez_mobile/mail/mail.dart';
import 'package:ppfeez_mobile/mail/mailboxes.dart';
import 'package:ppfeez_mobile/mail/pull.dart';

import '../ledger/fixture.dart';
import '../mail/fake_source.dart';
import '../mail/fixtures.dart';

void main() {
  test(
    'pull → set net → send → payment → summary, and no duplicates',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const secrets = FlutterSecureStorage();
      final db = AppDatabase(NativeDatabase.memory());
      final src = FakeSource();
      for (var n = 1; n <= 3; n++) {
        src.messages[n] = paymentEml(n); // $n.00 USD each
      }
      final store = _MemStore();
      final tmp = await Directory.systemTemp.createTemp('e2e');
      addTearDown(() => tmp.delete(recursive: true));
      final c = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          mailboxServiceProvider.overrideWithValue(
            MailboxService(db, secrets, connect: src.connect),
          ),
          mailPullerProvider.overrideWithValue(
            GmailPuller(db, secrets, connect: src.connect),
          ),
          ledgerWriterProvider.overrideWithValue(
            XlsxLedgerWriter(
              store,
              backupDir: () async => tmp,
              template: () async => template(),
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      addTearDown(db.close);
      final actions = c.read(actionsProvider);

      // 1. Gmail account and pull.
      final mb = await c
          .read(mailboxServiceProvider)
          .add(label: 'me', email: 'owner@example.com', password: 'abcdefgh');
      final last = await c
          .read(mailPullerProvider)
          .pull(mb, const PullNew())
          .last;
      expect((last.done, last.newTransactions), (true, 3));

      // 2. The emails carry no net: the owner enters a $0.10 fee on each.
      var txns = await db.select(db.transactions).get();
      for (final t in txns) {
        await actions.setNet(t, fee: 10);
      }
      txns = await db.select(db.transactions).get();

      // 3. Send all three to a file made from the template.
      final uri = Uri.parse('content://test/ledger.xlsx');
      store.files[uri] = template();
      final file = await actions.addFile(uri, 'ledger.xlsx', 'ledger');
      var p = await actions.previewSend(file, txns);
      expect((p.preview.toAdd.length, p.needsNet), (3, 0));
      expect(await actions.append(file, p.preview.toAdd), 3);

      // 4. A payment of $1.00.
      final info = await c.read(ledgerWriterProvider).inspect(uri);
      await actions.recordPayment(
        file: file,
        sheet: info.sheets.first.name,
        currency: 'USD',
        amountMinor: 100,
        paidAt: DateTime.utc(2026, 11, 21),
        method: 'USDT',
      );

      // 5. The summary follows the workbook: net 0.90+1.90+2.90 = 5.70, 3% once on
      //    the sum = 0.17, minus the payment.
      final s = (await c.read(ledgerWriterProvider).inspect(uri))
          .sheets
          .first
          .summary;
      expect(
        (
          s.grossBeforeCommission,
          s.commission,
          s.netAfterCommission,
          s.paymentsPaid,
          s.paymentsCount,
          s.transfersCount,
          s.remaining,
        ),
        (570, 17, 553, 100, 1, 3, 453),
      );

      // 6. The source message id (X-GM-MSGID, hex) is in the row.
      final sheet = ZipDecoder()
          .decodeBytes(store.files[uri]!)
          .findFile('xl/worksheets/sheet1.xml')!;
      expect(
        String.fromCharCodes(sheet.content as List<int>),
        contains((0x1a222570b7b80000 + 1).toRadixString(16)),
      );

      // 7. Sending again adds nothing; the database knows where each row went.
      p = await actions.previewSend(file, txns);
      expect((p.preview.toAdd.length, p.preview.alreadyInFile.length), (0, 3));
      expect((await db.select(db.fileItems).get()).length, 4);
    },
  );
}

class _MemStore implements DocumentStore {
  final files = <Uri, Uint8List>{};
  @override
  Future<Uint8List> read(Uri file) async => files[file]!;
  @override
  Future<void> write(Uri file, Uint8List bytes) async => files[file] = bytes;
  @override
  Future<String?> displayName(Uri file) async => file.pathSegments.last;
  @override
  Future<Uri?> pickExisting() async => null;
  @override
  Future<Uri?> create(String fileName) async => null;
}
