// Cross-check with a real spreadsheet engine (SPEC §6.10), run by CI in two steps:
//   LEDGER_LO_DIR=d flutter test test/ledger/libreoffice_test.dart   → d/fixture.xlsx
//   soffice --headless --convert-to xlsx --outdir d/recalc d/fixture.xlsx
//   LEDGER_LO_DIR=d flutter test test/ledger/libreoffice_test.dart   → compares
// Skipped when LEDGER_LO_DIR is not set.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/ledger/ledger.dart';
import 'package:ppfeez_mobile/ledger/xlsx.dart';

import 'fixture.dart';

Uint8List _fixture() {
  var bytes = newLedgerXlsx(template(), carryOver: carry(25000));
  // Odd cents so per-row rounding would drift from the workbook's own totals.
  final extra = [
    for (var i = 0; i < 60; i++)
      row(
        currency: ['USD', 'ILS', 'EUR'][i % 3],
        status: i % 11 == 0
            ? LedgerStatus.refunded
            : (i % 13 == 0 ? LedgerStatus.payment : LedgerStatus.completed),
        e: 1 + (i * 7919) % 25037,
        d: 2 + (i * 104729) % 90001,
        txn: 'FAKELO${i.toString().padLeft(11, '0')}',
        date: DateTime.utc(2026, 12, 1 + i % 28),
      ),
  ];
  (bytes, _) = appendXlsx(bytes, [...mixedRows(), ...extra]);
  return bytes;
}

void main() {
  final dir = Platform.environment['LEDGER_LO_DIR'];
  test('summary equals LibreOffice after recalculation', () {
    final fixture = _fixture();
    final recalc = File('$dir/recalc/fixture.xlsx');
    if (!recalc.existsSync()) {
      File('$dir/fixture.xlsx').writeAsBytesSync(fixture);
      markTestSkipped('fixture written; run LibreOffice, then this test again');
      return;
    }
    final lo = recalc.readAsBytesSync();
    final sheets = inspectXlsx(fixture).sheets;
    for (var i = 0; i < sheets.length; i++) {
      final s = sheets[i].summary;
      final xml = part(lo, 'xl/worksheets/sheet${i + 1}.xml');
      double v(String ref) {
        final m = RegExp('<c r="$ref"[^>]*>.*?<v>([^<]*)</v>').firstMatch(xml);
        expect(m, isNotNull, reason: '${sheets[i].name} $ref has no value');
        return double.parse(m![1]!);
      }

      // Money: ours must be LibreOffice's exact value rounded to the cent.
      for (final (ref, ours) in [
        ('C1', s.grossBeforeCommission),
        ('E1', s.commission),
        ('G1', s.netAfterCommission),
        ('J1', s.remaining),
        ('C2', s.paymentsPaid),
        ('G2', s.sentTotal),
      ]) {
        expect(
          (v(ref) * 100 - ours).abs(),
          lessThanOrEqualTo(0.500001),
          reason: '${sheets[i].name} $ref',
        );
      }
      expect(v('E2'), s.paymentsCount, reason: '${sheets[i].name} E2');
      expect(v('J2'), s.transfersCount, reason: '${sheets[i].name} J2');
    }
  }, skip: dir == null ? 'set LEDGER_LO_DIR (CI)' : false);
}
