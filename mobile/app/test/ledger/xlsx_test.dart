import 'dart:convert';

import 'package:archive/archive.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/ledger/documents.dart';
import 'package:ppfeez_mobile/ledger/ledger.dart';
import 'package:ppfeez_mobile/ledger/xlsx.dart';
import 'package:ppfeez_mobile/ledger/xlsx_ledger_writer.dart';

import 'fixture.dart';

const usd = 'xl/worksheets/sheet1.xml',
    ils = 'xl/worksheets/sheet2.xml',
    eur = 'xl/worksheets/sheet3.xml';

void main() {
  group('template', () {
    test('holds no e-mail, name or PayPal id', () {
      for (final MapEntry(key: name, value: data) in unzip(
        template(),
      ).entries) {
        final text = utf8.decode(data);
        expect(text.contains('@'), isFalse, reason: name);
        expect(
          RegExp(r'\b[0-9A-Z]{17}\b').hasMatch(text),
          isFalse,
          reason: name,
        );
      }
      // Payouts sheet: only its header row has values.
      final payouts = part(template(), 'xl/worksheets/sheet4.xml');
      expect(
        RegExp(r'<row r="(\d+)"[^>]*>(?:(?!</row>).)*<v>')
            .allMatches(payouts)
            .map((m) => m[1]),
        ['1'],
      );
      for (final s in inspectXlsx(template()).sheets) {
        expect(s.lastDataRow, 3);
        expect(s.nextNumber, 1);
        expect(
          s.summary.grossBeforeCommission +
              s.summary.transfersCount +
              s.summary.paymentsCount,
          0,
        );
      }
    });

    test('set commission: only that sheet, and the summary follows', () {
      final out = setCommissionXlsx(template(), 'PayPal Transfers', 450);
      final (withRows, _) = appendXlsx(out, [row(e: 10000)]);
      final sheets = inspectXlsx(withRows).sheets;
      expect(sheets.map((s) => s.commissionBps), [450, 300, 300]);
      expect(sheets.first.summary.commission, 450); // 4.5% of 100.00
      expect(
        () => setCommissionXlsx(template(), 'nope', 450),
        throwsA(isA<LedgerException>()),
      );
    });

    test('inspect finds the three currency sheets', () {
      final info = inspectXlsx(template());
      expect(
        info.sheets.map(
          (s) => (s.name, s.currency, s.commissionBps, s.freeRows),
        ),
        [
          ('PayPal Transfers', 'USD', 300, 399),
          ('حوالات شيكل ₪', 'ILS', 300, 399),
          ('حوالات يورو €', 'EUR', 300, 399),
        ],
      );
    });

    test(
      'new file: rate in M1 and labels, calcChain gone, carried balance first',
      () {
        final out = newLedgerXlsx(
          template(),
          commissionBps: 250,
          carryOver: carry(25000),
        );
        expect(cell(out, usd, 'M1'), '<c r="M1" s="28"><v>0.025</v></c>');
        expect(cell(out, ils, 'M1'), '<c r="M1" s="28"><v>0.025</v></c>');
        expect(
          part(out, 'xl/sharedStrings.xml'),
          contains('Commission (2.5%)'),
        );
        expect(part(out, 'xl/sharedStrings.xml'), isNot(contains('3%')));
        expect(unzip(out).containsKey('xl/calcChain.xml'), isFalse);
        expect(part(out, '[Content_Types].xml'), isNot(contains('calcChain')));
        expect(
          part(out, 'xl/_rels/workbook.xml.rels'),
          isNot(contains('calcChain')),
        );
        expect(
          part(out, 'xl/workbook.xml'),
          contains(
            '<calcPr calcId="191028" forceFullCalc="1" fullCalcOnLoad="1" />',
          ),
        );
        final s = inspectXlsx(out).sheets.first;
        expect((s.commissionBps, s.lastDataRow, s.nextNumber), (250, 4, 2));
        expect(
          cell(out, usd, 'J4'),
          '<c r="J4" s="5" t="inlineStr"><is><t>رصيد مُرحّل</t></is></c>',
        );
        expect(s.summary.remaining, 25000);
      },
    );
  });

  group('append', () {
    late Uint8List before, after;
    late SendResult result;
    setUpAll(() {
      before = template();
      (after, result) = appendXlsx(before, mixedRows());
    });

    test('writes each row kind with the right values and keeps styles', () {
      // USD row 4: transfer.
      expect(cell(after, usd, 'A4'), '<c r="A4" s="5"><v>1</v></c>');
      expect(
        cell(after, usd, 'B4'),
        '<c r="B4" s="4"><v>46358</v></c>',
      ); // 2026-12-02
      expect(
        cell(after, usd, 'C4'),
        '<c r="C4" s="3" t="inlineStr"><is><t>Test Sender</t></is></c>',
      );
      expect(cell(after, usd, 'D4'), '<c r="D4" s="1"><v>103.50</v></c>');
      expect(cell(after, usd, 'E4'), '<c r="E4" s="1"><v>100.00</v></c>');
      expect(
        cell(after, usd, 'J4'),
        '<c r="J4" s="5" t="inlineStr"><is><t>مكتملة</t></is></c>',
      );
      expect(
        cell(after, usd, 'K4'),
        '<c r="K4" s="23" t="inlineStr"><is><t>مطابق</t></is></c>',
      );
      expect(
        cell(after, usd, 'N4'),
        '<c r="N4" s="21" t="inlineStr"><is><t>FAKE0000000000001</t></is></c>',
      );
      expect(
        cell(after, usd, 'P4'),
        startsWith('<c r="P4" s="34" t="inlineStr">'),
      ); // absent in template: column style
      expect(
        cell(after, usd, 'R4'),
        '<c r="R4" t="inlineStr"><is><t>USD</t></is></c>',
      );
      // Formulas and the hidden "sent" flag are untouched.
      for (final ref in ['F4', 'G4', 'H4', 'I4']) {
        expect(cell(after, usd, ref), cell(before, usd, ref), reason: ref);
      }
      // Row 5: 0.50 exact. Row 7: refund. Row 8: payment. Row 9: sent (negative D).
      expect(cell(after, usd, 'E5'), '<c r="E5" s="1"><v>0.50</v></c>');
      expect(cell(after, usd, 'J7'), contains('<t>مرجعة</t>'));
      expect(cell(after, usd, 'D8'), '<c r="D8" s="1"/>');
      expect(cell(after, usd, 'E8'), '<c r="E8" s="1"><v>50.00</v></c>');
      expect(cell(after, usd, 'C8'), contains('<t>payment</t>'));
      expect(cell(after, usd, 'U8'), contains('<t>USDT</t>'));
      expect(cell(after, usd, 'V8'), contains('<t>TRC20 (TRX)</t>'));
      expect(cell(after, usd, 'X8'), contains('<t>TFakeWallet000</t>'));
      expect(cell(after, usd, 'D9'), '<c r="D9" s="1"><v>-10.00</v></c>');
      expect(cell(after, usd, 'J9'), contains('<t>معاملة إرسال</t>'));
      // ILS: D in shekels, E in dollars; U (rate formula) untouched; payment columns shifted.
      expect(cell(after, ils, 'D4'), '<c r="D4" s="30"><v>370.00</v></c>');
      expect(cell(after, ils, 'E4'), '<c r="E4" s="1"><v>100.00</v></c>');
      expect(cell(after, ils, 'U4'), cell(before, ils, 'U4'));
      expect(cell(after, eur, 'D4'), '<c r="D4" s="32"><v>92.00</v></c>');
      expect(
        result.written.map((w) => (w.sheetName, w.rowNumber, w.seqNumber)),
        [
          for (var i = 0; i < 8; i++) ('PayPal Transfers', 4 + i, 1 + i),
          ('حوالات شيكل ₪', 4, 1),
          ('حوالات يورو €', 4, 1),
        ],
      );
    });

    test('everything else is byte-identical', () {
      final a = unzip(before), b = unzip(after);
      final edited = {
        usd,
        ils,
        eur,
        'xl/workbook.xml',
        '[Content_Types].xml',
        'xl/_rels/workbook.xml.rels',
      };
      expect(b.keys.toSet(), a.keys.toSet().difference({'xl/calcChain.xml'}));
      for (final name in b.keys.where((n) => !edited.contains(n))) {
        expect(
          b[name],
          a[name],
          reason: name,
        ); // styles, Payouts sheet, theme, strings…
      }
      final usdRows = {for (var r = 4; r <= 11; r++) r};
      expect(
        withoutRows(utf8.decode(b[usd]!), usdRows),
        withoutRows(utf8.decode(a[usd]!), usdRows),
      );
      expect(
        withoutRows(utf8.decode(b[ils]!), {4}),
        withoutRows(utf8.decode(a[ils]!), {4}),
      );
      // Spelled out: conditional formatting, validation lists and hidden columns survive.
      final sheet = utf8.decode(b[usd]!);
      expect(sheet, contains('<conditionalFormatting sqref="A4:X402">'));
      expect(sheet, contains('<dataValidations count="4">'));
      expect(
        sheet,
        contains(
          '<col min="9" max="9" width="6.9921875" style="34" hidden="1" customWidth="1" />',
        ),
      );
    });

    test('summary matches the workbook formulas', () {
      final s = inspectXlsx(after).sheets.first;
      // completed 100 + 0.50 + 33.33, refund −20 → 113.83; 3% once on the sum = 3.4149 → 3.41.
      expect(s.summary.grossBeforeCommission, 11383);
      expect(s.summary.commission, 341);
      expect(s.summary.netAfterCommission, 11042);
      expect(s.summary.paymentsPaid, 5000);
      expect(s.summary.paymentsCount, 1);
      expect(s.summary.sentTotal, 1000);
      expect(s.summary.remaining, 11042 - 5000 - 1000);
      expect(s.summary.transfersCount, 3);
      expect((s.lastDataRow, s.nextNumber, s.freeRows), (11, 9, 391));
    });

    test('sorted by date whatever the selection order', () {
      final rows = [
        row(e: 100, txn: 'FAKEORDER00000003', date: DateTime.utc(2026, 12, 3)),
        row(e: 100, txn: 'FAKEORDER00000001', date: DateTime.utc(2026, 12, 1)),
        row(e: 100, txn: 'FAKEORDER00000002', date: DateTime.utc(2026, 12, 2)),
      ];
      final (out, res) = appendXlsx(template(), rows);
      expect(res.written.map((w) => w.row.txnId), [
        'FAKEORDER00000001',
        'FAKEORDER00000002',
        'FAKEORDER00000003',
      ]);
      expect(cell(out, usd, 'N6'), contains('FAKEORDER00000003'));
    });

    test('no duplicates: column N of any sheet, and within one batch', () {
      final p = previewXlsx(after, [
        row(e: 1, txn: 'FAKE0000000000001'),
        row(
          currency: 'EUR',
          e: 1,
          txn: 'FAKE0000000000008',
        ), // already on the ILS sheet
        row(e: 1, txn: 'FAKENEW0000000001'),
        row(e: 1, txn: 'FAKENEW0000000001'),
        row(e: 1, currency: 'GBP', txn: 'FAKEGBP0000000001'),
      ]);
      expect(p.toAdd.map((r) => r.txnId), ['FAKENEW0000000001']);
      expect(p.alreadyInFile.map((r) => r.txnId), [
        'FAKE0000000000001',
        'FAKE0000000000008',
        'FAKENEW0000000001',
      ]);
      expect(p.rejected.values, ['لا توجد ورقة لهذه العملة (GBP) في الملف']);
      final (again, res) = appendXlsx(
        after,
        mixedRows().where((r) => r.txnId != null).toList(),
      );
      expect(res.written, isEmpty);
      expect(inspectXlsx(again).sheets.first.lastDataRow, 11);
    });

    test('writes after the last row with E, not into a gap', () {
      final gap = unzip(after);
      final xml = utf8
          .decode(gap[usd]!)
          .replaceFirst(
            '<c r="E6" s="1"><v>33.33</v></c>',
            '<c r="E6" s="1"/>',
          );
      expect(xml, isNot(contains('33.33')));
      final (out, res) = appendXlsx(rezip(gap..[usd] = utf8.encode(xml)), [
        row(e: 1, txn: 'FAKEGAP0000000001'),
      ]);
      expect(res.written.single.rowNumber, 12);
    });

    test('refuses to overwrite a cell someone filled by hand', () {
      final m = unzip(template());
      final xml = utf8
          .decode(m[usd]!)
          .replaceFirst(
            '<c r="L4" s="16" />',
            '<c r="L4" s="16" t="inlineStr"><is><t>hand note</t></is></c>',
          );
      expect(
        () => appendXlsx(rezip(m..[usd] = utf8.encode(xml)), [
          row(e: 1, txn: 'FAKEHAND000000001'),
        ]),
        throwsA(
          isA<LedgerException>().having((e) => e.code, 'code', 'write_failed'),
        ),
      );
    });
  });

  test(
    'capacity: warns near the end, refuses when full, never inserts rows',
    () {
      var bytes = template();
      (bytes, _) = appendXlsx(bytes, [
        for (var i = 0; i < 380; i++)
          row(e: 100, txn: 'FAKEFILL${i.toString().padLeft(9, '0')}'),
      ]);
      var s = inspectXlsx(bytes).sheets.first;
      expect((s.lastDataRow, s.freeRows, s.nextNumber), (383, 19, 381));
      expect(s.freeRows <= nearlyFullRows, isTrue);
      final batch = [
        for (var i = 0; i < 20; i++)
          row(e: 100, txn: 'FAKEMORE${i.toString().padLeft(9, '0')}'),
      ];
      final p = previewXlsx(bytes, batch);
      expect((p.toAdd.length, p.rejected.length), (19, 1));
      expect(
        () => appendXlsx(bytes, batch),
        throwsA(
          isA<LedgerException>().having((e) => e.code, 'code', 'file_full'),
        ),
      );
      (bytes, _) = appendXlsx(bytes, batch.take(19).toList());
      s = inspectXlsx(bytes).sheets.first;
      expect((s.lastDataRow, s.freeRows), (402, 0));
      expect(
        cell(bytes, usd, 'G404'),
        cell(template(), usd, 'G404'),
      ); // totals block not moved
      expect(s.summary.transfersCount, 399);
    },
  );

  test('reads the decimals Excel really stores (float noise, exponent)', () {
    final m = unzip(
      appendXlsx(template(), [
        row(e: 100, txn: 'FAKERAW0000000001'),
        row(e: 100, txn: 'FAKERAW0000000002'),
      ]).$1,
    );
    final xml = utf8
        .decode(m[usd]!)
        .replaceFirst(
          '<c r="E4" s="1"><v>1.00</v></c>',
          '<c r="E4" s="1"><v>99.999999999999986</v></c>',
        )
        .replaceFirst(
          '<c r="E5" s="1"><v>1.00</v></c>',
          '<c r="E5" s="1"><v>1.2E-2</v></c>',
        );
    final s = inspectXlsx(rezip(m..[usd] = utf8.encode(xml)))
        .sheets
        .first
        .summary;
    expect(s.grossBeforeCommission, 10001); // 100.00 + 0.012 → 0.01
    expect(s.commission, 300); // 3% of 100.01 = 3.0003
  });

  test('layout errors name the missing column; junk is unreadable', () {
    final m = unzip(template());
    final xml = utf8
        .decode(m[usd]!)
        .replaceFirst('<c r="N3" s="14" t="s"><v>23</v></c>', '');
    expect(
      () => inspectXlsx(rezip(m..[usd] = utf8.encode(xml))),
      throwsA(
        isA<LedgerException>().having(
          (e) => e.message,
          'message',
          contains('رقم المعاملة'),
        ),
      ),
    );
    expect(
      () => inspectXlsx(Uint8List.fromList([1, 2, 3])),
      throwsA(
        isA<LedgerException>().having((e) => e.code, 'code', 'file_unreadable'),
      ),
    );
  });

  group('XlsxLedgerWriter', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('ledger'));
    tearDown(() => tmp.deleteSync(recursive: true));
    final uri = Uri.parse('content://test/ledger.xlsx');

    test('backs up, writes, reads back', () async {
      final store = _MemStore({uri: template()});
      final w = XlsxLedgerWriter(
        store,
        backupDir: () async => tmp,
        template: () async => template(),
      );
      final res = await w.append(uri, mixedRows());
      expect(res.written, hasLength(10));
      expect(
        File('${tmp.path}/ledger.previous.xlsx').readAsBytesSync(),
        template(),
      );
      expect((await w.inspect(uri)).sheets.first.lastDataRow, 11);
    });

    test('a failed write puts the original back', () async {
      final store = _MemStore({uri: template()})..corruptNextWrite = true;
      final w = XlsxLedgerWriter(
        store,
        backupDir: () async => tmp,
        template: () async => template(),
      );
      await expectLater(
        w.append(uri, mixedRows()),
        throwsA(
          isA<LedgerException>().having((e) => e.code, 'code', 'write_failed'),
        ),
      );
      expect(store.files[uri], template());
    });

    test('createFromTemplate saves where the owner picks', () async {
      final store = _MemStore({});
      final w = XlsxLedgerWriter(
        store,
        backupDir: () async => tmp,
        template: () async => template(),
      );
      final created = await w.createFromTemplate(
        'Client A',
        commissionBps: 500,
        carryOver: carry(1234),
      );
      expect(store.created, ['Client A.xlsx']);
      final s = (await w.inspect(created)).sheets.first;
      expect((s.commissionBps, s.summary.remaining), (500, 1234));
    });
  });
}

Uint8List rezip(Map<String, Uint8List> parts) {
  final a = Archive();
  parts.forEach((n, d) => a.addFile(ArchiveFile.bytes(n, d)));
  return ZipEncoder().encodeBytes(a);
}

class _MemStore implements DocumentStore {
  _MemStore(this.files);
  final Map<Uri, Uint8List> files;
  final created = <String>[];
  bool corruptNextWrite = false;

  @override
  Future<Uint8List> read(Uri file) async =>
      files[file] ?? (throw StateError('no file'));
  @override
  Future<void> write(Uri file, Uint8List bytes) async {
    files[file] = corruptNextWrite
        ? Uint8List.fromList(bytes.take(10).toList())
        : bytes;
    corruptNextWrite = false;
  }

  @override
  Future<String?> displayName(Uri file) async => file.pathSegments.last;
  @override
  Future<Uri?> pickExisting() async => null;
  @override
  Future<Uri?> create(String fileName) async {
    created.add(fileName);
    return Uri.parse('content://test/new/${Uri.encodeComponent(fileName)}');
  }
}
