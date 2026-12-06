import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ppfeez_mobile/app/input.dart';
import 'package:ppfeez_mobile/app/providers.dart';
import 'package:ppfeez_mobile/app/rows.dart';
import 'package:ppfeez_mobile/app/theme.dart';
import 'package:ppfeez_mobile/core/dates.dart';
import 'package:ppfeez_mobile/data/database.dart';
import 'package:ppfeez_mobile/ledger/ledger.dart';

import '../ui/fakes.dart';

import 'package:ppfeez_mobile/ui/screens/file_screen.dart';

Transaction txn({
  String type = 'received',
  String status = 'completed',
  int? net = 9700,
}) => Transaction(
  id: 7,
  paypalTxnId: 'T1',
  type: type,
  eventStatus: status,
  senderName: 'A',
  recipientEmail: 'me@example.com',
  subject: "You've got money",
  currency: 'USD',
  grossMinor: 10000,
  netUsdMinor: net,
  receivedAt: '2026-12-05T10:00:00Z',
);

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  test('parseMinor reads typed amounts exactly, without doubles', () {
    expect(parseMinor('1,250.5', 'USD'), 125050);
    expect(parseMinor('٢٥٫٧٥', 'USD'), 2575);
    expect(parseMinor('-3', 'USD'), -300);
    expect(parseMinor('0.1', 'USD'), 10);
    expect(parseMinor('1000', 'JPY'), 1000);
    expect(parseMinor('1.5', 'JPY'), isNull);
    expect(parseMinor('1.234', 'USD'), isNull);
    expect(parseMinor('abc', 'USD'), isNull);
    expect(parseMinor('', 'USD'), isNull);
  });

  test('rows: status, sign of sent gross, transfer key, needs net', () {
    expect(rowFromTxn(txn(net: null)), isNull);
    final r = rowFromTxn(txn())!;
    expect(
      (r.status, r.grossMinor, r.amountUsdMinor),
      (LedgerStatus.completed, 10000, 9700),
    );
    expect(r.transferKey, 'me@example.com|T1');
    expect(rowFromTxn(txn(type: 'sent'))!.grossMinor, -10000);
    expect(statusOf(txn(type: 'refund')), LedgerStatus.refunded);
    expect(statusOf(txn(status: 'pending')), LedgerStatus.pending);
  });

  test('summary follows the workbook: commission once on the sum', () {
    LedgerRow row(int e, LedgerStatus s) => LedgerRow(
      sheetCurrency: 'USD',
      date: DateTime(2026),
      name: 'x',
      amountUsdMinor: e,
      status: s,
      sourceKind: 'txn',
      sourceId: 0,
    );
    final s = summarize([
      row(3333, LedgerStatus.completed),
      row(3333, LedgerStatus.completed),
      row(1000, LedgerStatus.payment),
      row(500, LedgerStatus.sent),
      row(9999, LedgerStatus.pending),
    ], 300);
    expect(s.commission, 200); // round(66.66 × 3%) = 2.00, not 1.00 + 1.00
    expect(s.netAfterCommission, 6466);
    expect(s.remaining, 6466 - 1000 - 500);
    expect((s.transfersCount, s.paymentsCount), (2, 1));
  });

  test('bucketize: daily, weekly and monthly totals of transfers only', () {
    final now = DateTime(2026, 12, 5, 12);
    WrittenItem item(String kind, int amount, DateTime at) =>
        WrittenItem(kind, 'x', amount, at, 1, 'PayPal Transfers');
    final items = [
      item('txn', 100, DateTime(2026, 12, 5, 9)),
      item('txn', 50, DateTime(2026, 12, 4, 23)),
      item('payment', 999, DateTime(2026, 12, 5, 9)),
      item('txn', 7, DateTime(2026, 11, 2)),
    ];
    final daily = bucketize(items, Period.daily, now);
    expect(daily.map((b) => b.value), [0, 0, 0, 0, 0, 50, 100]);
    expect(daily.last.label, '5/12');
    expect(bucketize(items, Period.weekly, now).last.value, 150);
    final monthly = bucketize(items, Period.monthly, now);
    expect((monthly.last.label, monthly.last.value), ('12/26', 150));
    expect(monthly[monthly.length - 2].value, 7);
  });

  test(
    'a payment the file refused is not kept (no duplicate on retry)',
    () async {
      final c = ProviderContainer(
        overrides: fakeOverrides(writer: _FullWriter()),
      );
      addTearDown(c.dispose);
      final db = c.read(databaseProvider);
      final file = await c
          .read(actionsProvider)
          .addFile(Uri.parse('content://t/a.xlsx'), 'a.xlsx', 'a');
      Future<void> pay() => c
          .read(actionsProvider)
          .recordPayment(
            file: file,
            sheet: 'PayPal Transfers',
            currency: 'USD',
            amountMinor: 100,
            paidAt: DateTime.utc(2026, 12, 5),
          );
      await expectLater(pay(), throwsA(isA<LedgerException>()));
      await expectLater(pay(), throwsA(isA<LedgerException>()));
      expect(await db.select(db.payments).get(), isEmpty);
    },
  );

  test('dates show as YYYY-MM-DD', () {
    expect(formatDate(DateTime(2026, 3, 7)), '2026-03-07');
  });

  test('every text colour is at least 4.5:1 on every surface', () {
    for (final fg in [
      AppColors.textPrimary,
      AppColors.textSecondary,
      AppColors.primaryText,
      AppColors.positive,
      AppColors.negative,
      AppColors.warning,
    ]) {
      for (final bg in [
        AppColors.bgDeep,
        AppColors.surfaceSolid,
        AppColors.surfaceHigh,
      ]) {
        expect(
          contrast(fg, bg),
          greaterThanOrEqualTo(4.5),
          reason: '$fg on $bg',
        );
      }
    }
    expect(
      contrast(Colors.white, AppColors.primary),
      greaterThanOrEqualTo(4.5),
    );
  });
}

class _FullWriter extends FakeLedgerWriter {
  @override
  Future<SendResult> append(Uri file, List<LedgerRow> rows) async =>
      throw const LedgerException('file_full', 'full');
}
