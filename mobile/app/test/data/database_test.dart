import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/data/database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  TransactionsCompanion txn(String id) => TransactionsCompanion.insert(
    paypalTxnId: id,
    type: 'received',
    eventStatus: 'completed',
    senderName: 'Test Sender',
    subject: "You've got money",
    currency: 'USD',
    grossMinor: 10000,
    receivedAt: '2026-12-05T10:00:00Z',
  );

  test('a PayPal transaction id is stored once', () async {
    await db.into(db.transactions).insert(txn('2R860753G39418615'));
    expect(
      () => db.into(db.transactions).insert(txn('2R860753G39418615')),
      throwsA(isA<SqliteException>()),
    );
    final row = await db.select(db.transactions).getSingle();
    expect(row.feeMinor, isNull); // "needs net" until the owner enters it
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db
          .into(db.fileItems)
          .insert(
            FileItemsCompanion.insert(
              fileId: 99,
              sheetName: 'PayPal Transfers',
              itemKind: 'txn',
              itemId: 1,
              rowNumber: 120,
              seqNumber: 115,
              sentAt: '2026-12-05T10:00:00Z',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('an item is recorded once per file', () async {
    final fileId = await db
        .into(db.ledgerFiles)
        .insert(
          LedgerFilesCompanion.insert(
            title: 'December',
            uri: 'content://x/1',
            displayPath: 'December.xlsx',
          ),
        );
    final txnId = await db
        .into(db.transactions)
        .insert(txn('1GL78094M8564320R'));
    final item = FileItemsCompanion.insert(
      fileId: fileId,
      sheetName: 'PayPal Transfers',
      itemKind: 'txn',
      itemId: txnId,
      rowNumber: 120,
      seqNumber: 115,
      sentAt: '2026-12-05T10:00:00Z',
    );
    await db.into(db.fileItems).insert(item);
    expect(
      () => db.into(db.fileItems).insert(item),
      throwsA(isA<SqliteException>()),
    );
    expect(await db.select(db.fileItems).get(), hasLength(1));
  });
}
