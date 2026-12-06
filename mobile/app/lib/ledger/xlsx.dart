// The Excel engine (SPEC §6): surgical edits of the XML inside an .xlsx, bytes in,
// bytes out, no I/O. Only the cells the app owns in the written rows change; every
// other row, part and attribute is copied through untouched.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../core/money.dart';
import '../l10n/strings_ar.dart';
import 'ledger.dart';

/// Columns, found by header text (SPEC §5.1). Each header is split on new lines
/// and " / "; a column matches when one of its parts equals a key.
enum _F {
  num('الرقم #', ['#']),
  date('التاريخ', ['date']),
  name('اسم المرسل', ['sender name']),
  gross('المبلغ الكامل', [
    'full paypal amount',
    'amount in ils',
    'amount in eur',
  ]),
  amount('قيمة التحويل', ['amount', 'usd amount']),
  net('الصافي', [
    'net amount',
  ]), // read only: its totals formula gives the table's range
  status('الحالة', ['status']),
  matched('المطابقة', ['matched']),
  note('ملاحظات', ['notes']),
  description('البيان', ['description']),
  txnId('رقم المعاملة', ['transaction id']),
  transferKey('معرف الحوالة', ['transfer key']),
  senderEmail('بريد المرسل', ['sender paypal email']),
  recipientEmail('بريد المستلم', ['recipient email']),
  paypalCurrency('عملة PayPal', ['عملة paypal']),
  messageId('معرف الرسالة', ['source message id']),
  messageStatus('الحالة في الرسالة', ['الحالة في الرسالة']),
  method('طريقة الدفع', ['payment method']),
  network('الشبكة / المنصة', ['network']),
  payTxId('رقم حوالة الدفعة', ['payment txid']),
  wallet('عنوان المحفظة', ['wallet address']);

  const _F(this.label, this.keys);
  final String label;
  final List<String> keys;
}

const _currencyByGrossHeader = {
  'full paypal amount': 'USD',
  'amount in ils': 'ILS',
  'amount in eur': 'EUR',
};

/// Reads the sheets, columns, rate, free rows and summary (SPEC §6.1).
LedgerFileInfo inspectXlsx(Uint8List bytes) =>
    LedgerFileInfo([for (final s in _Book(bytes).sheets) s.info()]);

/// Splits [rows] into new, already in the file (column N of any sheet, or twice
/// in the batch) and rejected; [SendPreview.toAdd] is in writing order (by date).
SendPreview previewXlsx(Uint8List bytes, List<LedgerRow> rows) =>
    _plan(_Book(bytes), rows).preview;

/// Writes [rows] (only those [previewXlsx] would add) and returns the new file.
/// Throws `file_full` instead of writing part of a batch. The output is re-read
/// and checked before it is returned.
(Uint8List, SendResult) appendXlsx(Uint8List bytes, List<LedgerRow> rows) {
  final book = _Book(bytes);
  final plan = _plan(book, rows);
  if (plan.overflow != null) throw plan.overflow!;
  final written = <WrittenRow>[];
  for (final sheet in book.sheets) {
    var rowNum = sheet.lastDataRow, seq = sheet.nextNumber;
    for (final row in plan.preview.toAdd) {
      if (row.sheetCurrency.toUpperCase() != sheet.currency) continue;
      sheet.writeRow(++rowNum, _cells(row, seq, sheet.currency));
      written.add(WrittenRow(row, sheet.name, rowNum, seq++));
    }
  }
  final out = book.encode();
  _selfCheck(bytes, out, written);
  return (out, SendResult(written));
}

/// A new ledger from the bundled template: commission rate in M1 of every sheet
/// (and in the "3%" labels), then an optional first `رصيد مُرحّل` row.
Uint8List newLedgerXlsx(
  Uint8List template, {
  int? commissionBps,
  LedgerRow? carryOver,
}) {
  final book = _Book(template);
  if (commissionBps != null) {
    if (commissionBps < 0 || commissionBps > maxBps) {
      throw ArgumentError.value(commissionBps);
    }
    for (final s in book.sheets) {
      s.writeRow(1, {
        'M': _Cell.number(_scaledToPlain(commissionBps, 4)),
      }, allowFilled: true);
    }
    const ss = 'xl/sharedStrings.xml';
    if (book.parts.containsKey(ss)) {
      final pct = '${_scaledToPlain(commissionBps, 2)}%';
      book.parts[ss] = utf8.encode(book.text(ss).replaceAll('3%', pct));
    }
  }
  final out = book.encode();
  return carryOver == null ? out : appendXlsx(out, [carryOver]).$1;
}

/// Sets the commission rate (M1) of [sheetName]. The "3%" labels of an existing
/// file are the owner's text and are left alone.
Uint8List setCommissionXlsx(Uint8List bytes, String sheetName, int bps) {
  if (bps < 0 || bps > maxBps) throw ArgumentError.value(bps);
  final book = _Book(bytes);
  final sheet = book.sheets.where((s) => s.name == sheetName).firstOrNull;
  if (sheet == null) {
    throw LedgerException('ledger_layout', S.ledgerMissingRate(sheetName));
  }
  sheet.writeRow(1, {
    'M': _Cell.number(_scaledToPlain(bps, 4)),
  }, allowFilled: true);
  final out = book.encode();
  final check = inspectXlsx(out).sheets.firstWhere((s) => s.name == sheetName);
  if (check.commissionBps != bps) throw StateError('rate not written');
  return out;
}

// ---------------------------------------------------------------- planning

typedef _Plan = ({SendPreview preview, LedgerException? overflow});

_Plan _plan(_Book book, List<LedgerRow> rows) {
  final inFile = {for (final s in book.sheets) ...s.txnIds};
  final toAdd = <LedgerRow>[], already = <LedgerRow>[];
  final rejected = <LedgerRow, String>{};
  final sorted = [...rows]..sort((a, b) => a.date.compareTo(b.date)); // stable
  for (final row in sorted) {
    final cur = row.sheetCurrency.toUpperCase();
    final id = row.txnId?.trim() ?? '';
    if (!book.sheets.any((s) => s.currency == cur)) {
      rejected[row] = S.ledgerNoSheetForCurrency(cur);
    } else if (id.isNotEmpty && !inFile.add(id)) {
      already.add(row);
    } else {
      toAdd.add(row);
    }
  }
  LedgerException? overflow;
  for (final s in book.sheets) {
    final mine = toAdd
        .where((r) => r.sheetCurrency.toUpperCase() == s.currency)
        .toList();
    if (mine.length <= s.freeRows) continue;
    final msg = S.ledgerFull(s.name, s.freeRows);
    overflow ??= LedgerException('file_full', msg);
    for (final r in mine.skip(s.freeRows)) {
      toAdd.remove(r);
      rejected[r] = msg;
    }
  }
  return (
    preview: SendPreview(
      toAdd: toAdd,
      alreadyInFile: already,
      rejected: rejected,
    ),
    overflow: overflow,
  );
}

Map<String, _Cell> _cells(LedgerRow r, int seq, String sheetCurrency) {
  _Cell? text(String? v) =>
      v == null || v.trim().isEmpty ? null : _Cell.text(v);
  return {
    _F.num.name: _Cell.number('$seq'),
    _F.date.name: _Cell.number('${_excelSerial(r.date)}'),
    if (text(r.name) != null) _F.name.name: text(r.name)!,
    if (r.grossMinor != null)
      _F.gross.name: _Cell.number(formatPlain(r.grossMinor!, sheetCurrency)),
    _F.amount.name: _Cell.number(formatPlain(r.amountUsdMinor, 'USD')),
    _F.status.name: _Cell.text(r.status.label),
    _F.matched.name: _Cell.text(r.matched),
    for (final (f, v) in [
      (_F.note, r.note),
      (_F.description, r.description),
      (_F.txnId, r.txnId),
      (_F.transferKey, r.transferKey),
      (_F.senderEmail, r.senderEmail),
      (_F.recipientEmail, r.recipientEmail),
      (_F.paypalCurrency, r.paypalCurrency),
      (_F.messageId, r.messageId),
      (_F.messageStatus, r.messageStatus),
      (_F.method, r.method),
      (_F.network, r.network),
      (_F.payTxId, r.payTxId),
      (_F.wallet, r.wallet),
    ])
      if (text(v) != null) f.name: text(v)!,
  };
}

/// Excel serial of the phone-local calendar day (the column is formatted d/m/yyyy).
int _excelSerial(DateTime d) {
  final l = d.toLocal();
  return DateTime.utc(
    l.year,
    l.month,
    l.day,
  ).difference(DateTime.utc(1899, 12, 30)).inDays;
}

// ---------------------------------------------------------------- self-check

/// Re-opens [out]: every part except the edited ones is byte-identical, the edited
/// sheets differ only in the written rows, and the written values read back.
void _selfCheck(Uint8List before, Uint8List out, List<WrittenRow> written) {
  try {
    final a = _Book(before), b = _Book(out);
    const touched = {
      'xl/workbook.xml',
      '[Content_Types].xml',
      'xl/_rels/workbook.xml.rels',
    };
    final sheetPaths = {for (final s in a.sheets) s.path};
    for (final name in a.parts.keys) {
      if (touched.contains(name) || name == 'xl/calcChain.xml') continue;
      final x = b.parts[name];
      if (x == null) throw StateError('missing $name');
      if (sheetPaths.contains(name)) continue;
      if (!_sameBytes(a.parts[name]!, x)) throw StateError('changed $name');
    }
    if (b.parts.containsKey('xl/calcChain.xml')) throw StateError('calcChain');
    for (final sa in a.sheets) {
      final sb = b.sheets.firstWhere((s) => s.name == sa.name);
      final rows = {
        for (final w in written)
          if (w.sheetName == sa.name) w.rowNumber,
      };
      if (sa.withoutRows(rows) != sb.withoutRows(rows)) {
        throw StateError('sheet ${sa.name}');
      }
      for (final w in written.where((w) => w.sheetName == sa.name)) {
        final txn = w.row.txnId?.trim() ?? '';
        if (sb.value(w.rowNumber, _F.amount) !=
                formatPlain(w.row.amountUsdMinor, 'USD') ||
            sb.value(w.rowNumber, _F.status) != w.row.status.label ||
            sb.value(w.rowNumber, _F.num) != '${w.seqNumber}' ||
            (txn.isNotEmpty && sb.value(w.rowNumber, _F.txnId) != txn)) {
          throw StateError('row ${w.rowNumber}');
        }
      }
      final n = rows.length;
      if (sb.lastDataRow != (n == 0 ? sa.lastDataRow : sa.lastDataRow + n)) {
        throw StateError('last row');
      }
    }
  } on LedgerException {
    rethrow;
  } catch (e) {
    throw LedgerException('write_failed', '${S.ledgerWriteFailed} ($e)');
  }
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// ---------------------------------------------------------------- package

class _Book {
  _Book(Uint8List bytes) {
    try {
      for (final f in ZipDecoder().decodeBytes(bytes).files) {
        if (f.isFile) parts[f.name] = f.content;
      }
      final ssPart = parts['xl/sharedStrings.xml'];
      shared = ssPart == null
          ? const []
          : [
              for (final si in XmlDocument.parse(
                utf8.decode(ssPart),
              ).findAllElements('si'))
                si.findAllElements('t').map((t) => t.innerText).join(),
            ];
      final rels = {
        for (final r in XmlDocument.parse(
          text('xl/_rels/workbook.xml.rels'),
        ).findAllElements('Relationship'))
          r.getAttribute('Id'): r.getAttribute('Target')!,
      };
      for (final s in XmlDocument.parse(
        text('xl/workbook.xml'),
      ).findAllElements('sheet')) {
        final rid = s.attributes.firstWhere((a) => a.name.local == 'id').value;
        final target = rels[rid]!;
        final path = target.startsWith('/')
            ? target.substring(1)
            : 'xl/$target';
        final sheet = _Sheet(this, s.getAttribute('name')!, path);
        if (sheet.headerRow != 0) sheets.add(sheet);
      }
    } on LedgerException {
      rethrow;
    } catch (_) {
      throw const LedgerException('file_unreadable', S.ledgerUnreadable);
    }
    if (sheets.isEmpty) {
      throw const LedgerException('ledger_layout', S.ledgerNoSheets);
    }
  }

  final parts = <String, Uint8List>{}; // zip order kept
  late final List<String> shared;
  final sheets = <_Sheet>[]; // currency sheets only

  String text(String name) => utf8.decode(parts[name]!);

  /// Writes edited sheets back, drops calcChain and asks Excel to recalculate on open.
  Uint8List encode() {
    for (final s in sheets) {
      if (s.edits.isNotEmpty) parts[s.path] = utf8.encode(s.withEdits());
    }
    if (parts.remove('xl/calcChain.xml') != null) {
      parts['[Content_Types].xml'] = utf8.encode(
        text('[Content_Types].xml').replaceAll(
          RegExp(r'<Override\b[^>]*PartName="/xl/calcChain\.xml"[^>]*/>'),
          '',
        ),
      );
      parts['xl/_rels/workbook.xml.rels'] = utf8.encode(
        text('xl/_rels/workbook.xml.rels').replaceAll(
          RegExp(r'<Relationship\b[^>]*Target="[^"]*calcChain\.xml"[^>]*/>'),
          '',
        ),
      );
    }
    // shortcut: a workbook without <calcPr> is left as is; Excel always writes one.
    parts['xl/workbook.xml'] = utf8.encode(
      text('xl/workbook.xml')
          .replaceFirstMapped(RegExp(r'<calcPr\b([^>]*?)(\s*/?)>'), (m) {
            final attrs = m[1]!.contains('fullCalcOnLoad=')
                ? m[1]!.replaceAll(
                    RegExp(r'fullCalcOnLoad="[^"]*"'),
                    'fullCalcOnLoad="1"',
                  )
                : '${m[1]} fullCalcOnLoad="1"';
            return '<calcPr$attrs${m[2]}>';
          }),
    );
    final zip = Archive();
    parts.forEach((name, data) => zip.addFile(ArchiveFile.bytes(name, data)));
    return ZipEncoder().encodeBytes(zip);
  }
}

// ---------------------------------------------------------------- sheet

/// `<row …/>` or `<row …>…</row>` (rows never nest; `<` in text is escaped).
final _rowRe = RegExp(r'<row\b[^>]*?/>|<row\b[^>]*>[\s\S]*?</row>');

class _Sheet {
  _Sheet(this.book, this.name, this.path) {
    xml = book.text(path);
    final start = xml.indexOf('<sheetData');
    final end = xml.indexOf('</sheetData>');
    if (start < 0) return;
    var implicit = 0;
    for (final m in _rowRe.allMatches(
      xml.substring(0, end < 0 ? xml.length : end),
      start,
    )) {
      final el = XmlDocument.parse(m[0]!).rootElement;
      final r = int.tryParse(el.getAttribute('r') ?? '') ?? implicit + 1;
      implicit = r;
      rows[r] = el;
    }
    for (var r = 1; r <= 20 && headerRow == 0; r++) {
      final parts = {
        for (final c in _cellsOf(r).entries)
          c.key: _headerParts(_text(c.value) ?? ''),
      };
      bool has(String k) => parts.values.any((p) => p.contains(k));
      // Status + Amount mark a ledger table; then every column must be there.
      if (has('status') && (has('amount') || has('usd amount'))) {
        headerRow = r;
        for (final f in _F.values) {
          final col = parts.entries
              .where((e) => f.keys.any(e.value.contains))
              .firstOrNull
              ?.key;
          if (col == null) {
            throw LedgerException(
              'ledger_layout',
              S.ledgerMissingColumn(name, f.label),
            );
          }
          cols[f] = col;
        }
        currency =
            parts[cols[_F.gross]]!
                .map((p) => _currencyByGrossHeader[p])
                .nonNulls
                .firstOrNull ??
            (throw LedgerException(
              'ledger_layout',
              S.ledgerMissingColumn(name, _F.gross.label),
            ));
      }
    }
    if (headerRow == 0) return;
    _readTable();
  }

  final _Book book;
  final String name, path;
  late final String xml;
  final rows = <int, XmlElement>{};
  final edits = <int, XmlElement>{};
  int headerRow = 0;
  final cols = <_F, int>{};
  late final String currency;
  late final int bps, lastPrepared;
  int lastDataRow = 0, maxNumber = 0;
  final txnIds = <String>{};
  late final SheetSummary summary;

  int get nextNumber => maxNumber + 1;
  int get freeRows => lastPrepared - lastDataRow;

  SheetInfo info() => SheetInfo(
    name: name,
    currency: currency,
    commissionBps: bps,
    lastDataRow: lastDataRow,
    nextNumber: nextNumber,
    freeRows: freeRows,
    summary: summary,
  );

  void _readTable() {
    final rate = _cellText(1, _colIndex('M'));
    final rateBps = rate == null ? null : _toScaled(rate, 4);
    if (rateBps == null) {
      throw LedgerException('ledger_layout', S.ledgerMissingRate(name));
    }
    // shortcut: a rate finer than 0.01% is rounded to whole bps; the summary may then differ by a cent.
    bps = rateBps;

    // The table ends where the totals' SUMIFS ranges end (G4:G402 in the template).
    final netCol = _colLetters(cols[_F.net]!);
    int? end;
    for (final r in rows.keys.where((r) => r > headerRow)) {
      final f = _cellsOf(r)[cols[_F.net]]?.getElement('f')?.innerText ?? '';
      final m = RegExp(
        'SUMIFS\\(\\\$?$netCol\\\$?(\\d+):\\\$?$netCol\\\$?(\\d+)',
      ).firstMatch(f);
      if (m != null) {
        end = int.parse(m[2]!);
        break;
      }
    }
    if (end == null) {
      throw LedgerException('ledger_layout', S.ledgerMissingTotals(name));
    }
    lastPrepared = end;

    var base = 0,
        paid = 0,
        paidCount = 0,
        sent = 0,
        carry = 0,
        completedCount = 0;
    lastDataRow = headerRow;
    for (var r = headerRow + 1; r <= lastPrepared; r++) {
      final status = value(r, _F.status);
      final eText = value(r, _F.amount);
      final id = value(r, _F.txnId)?.trim();
      if (id != null && id.isNotEmpty) txnIds.add(id);
      final n = num.tryParse(value(r, _F.num) ?? '');
      if (n != null && n > maxNumber) maxNumber = n.toInt();
      if (status == LedgerStatus.completed.label && value(r, _F.name) != null) {
        completedCount++;
      }
      if (eText == null) continue;
      lastDataRow = r;
      final e = _toScaled(eText, 2);
      if (e == null) {
        continue; // text in E: Excel's own formulas error out there too
      }
      if (status == LedgerStatus.completed.label) {
        base += e;
      } else if (status == LedgerStatus.refunded.label) {
        base -= e.abs();
      } else if (status == LedgerStatus.payment.label) {
        paid += e.abs();
        paidCount++;
      } else if (status == LedgerStatus.sent.label) {
        sent += e.abs();
      } else if (status == LedgerStatus.carriedBalance.label) {
        carry += e;
      }
    }
    // As the workbook: F = E×M1 per row unrounded, so commission is rounded once on the sum (§5.2).
    final commission = percentOf(base, bps);
    final net = base - commission;
    summary = SheetSummary(
      grossBeforeCommission: base,
      commission: commission,
      netAfterCommission: net,
      paymentsPaid: paid,
      paymentsCount: paidCount,
      sentTotal: sent,
      remaining: net - paid - sent + carry,
      transfersCount: completedCount,
    );
  }

  Map<int, XmlElement> _cellsOf(int r) {
    final out = <int, XmlElement>{};
    var implicit = 0;
    for (final c in rows[r]?.findElements('c') ?? const <XmlElement>[]) {
      final ref = c.getAttribute('r');
      implicit = ref == null ? implicit + 1 : _colIndex(ref);
      out[implicit] = c;
    }
    return out;
  }

  String? _text(XmlElement c) {
    final t = c.getAttribute('t');
    final String? v;
    if (t == 'inlineStr') {
      v = c.findAllElements('t').map((e) => e.innerText).join();
    } else {
      final raw = c.getElement('v')?.innerText;
      final i = t == 's' ? int.tryParse(raw ?? '') : null;
      v = t == 's'
          ? (i != null && i < book.shared.length ? book.shared[i] : null)
          : raw;
    }
    return v == null || v.isEmpty ? null : v;
  }

  String? _cellText(int r, int col) {
    final c = _cellsOf(r)[col];
    return c == null ? null : _text(c);
  }

  String? value(int r, _F f) => _cellText(r, cols[f]!);

  /// Sets cells of row [r] (keys: [_F] names or column letters), keeping each
  /// cell's style. Formula cells in the row lose their cached value.
  void writeRow(int r, Map<String, _Cell> cells, {bool allowFilled = false}) {
    final row = rows[r];
    if (row == null) {
      throw LedgerException('ledger_layout', S.ledgerMissingRow(name, r));
    }
    final byCol = {
      for (final e in cells.entries)
        _F.values
                    .where((f) => f.name == e.key)
                    .map((f) => cols[f]!)
                    .firstOrNull ??
                _colIndex(e.key):
            e.value,
    };
    // A prepared row is free if only the template defaults (J, K) are set in it.
    const defaults = {_F.status, _F.matched, _F.net};
    if (!allowFilled &&
        _F.values.any((f) => !defaults.contains(f) && value(r, f) != null)) {
      throw LedgerException('write_failed', S.ledgerRowNotEmpty(name, r));
    }
    final existing = _cellsOf(r);
    for (final MapEntry(key: col, value: cell) in byCol.entries) {
      var c = existing[col];
      if (c != null && c.getElement('f') != null) {
        throw LedgerException(
          'ledger_layout',
          S.ledgerFormulaCell(name, '${_colLetters(col)}$r'),
        );
      }
      if (c == null) {
        c = XmlElement(XmlName('c'), [
          XmlAttribute(XmlName('r'), '${_colLetters(col)}$r'),
        ]);
        final style = _defaultStyle(row, col);
        if (style != null) c.setAttribute('s', style);
        final after = existing.keys
            .where((k) => k < col)
            .fold(0, (a, b) => b > a ? b : a);
        row.children.insert(
          after == 0 ? 0 : row.children.indexOf(existing[after]!) + 1,
          c,
        );
        existing[col] = c;
      }
      c.children.clear();
      if (cell.isText) {
        c.setAttribute('t', 'inlineStr');
        final s = _xmlSafe(cell.value);
        c.children.add(
          XmlElement(XmlName('is'), [], [
            XmlElement(
              XmlName('t'),
              [
                if (s.trim() != s)
                  XmlAttribute(XmlName('xml:space'), 'preserve'),
              ],
              [XmlText(s)],
            ),
          ]),
        );
      } else {
        c.removeAttribute('t');
        c.children.add(XmlElement(XmlName('v'), [], [XmlText(cell.value)]));
      }
    }
    for (final c in existing.values) {
      if (c.getElement('f') == null) continue;
      c.removeAttribute('t');
      c.children.removeWhere((n) => n is XmlElement && n.name.local == 'v');
    }
    edits[r] = row;
  }

  /// A new cell takes the row's style if it has one, else the column's (as Excel shows it).
  String? _defaultStyle(XmlElement row, int col) {
    if (row.getAttribute('customFormat') == '1') return row.getAttribute('s');
    for (final m in RegExp(r'<col\b[^>]*>').allMatches(xml)) {
      final a = XmlDocument.parse('${m[0]!.replaceAll(RegExp(r'/?>$'), '')}/>')
          .rootElement;
      final min = int.parse(a.getAttribute('min')!),
          max = int.parse(a.getAttribute('max')!);
      if (col >= min && col <= max) return a.getAttribute('style');
    }
    return null;
  }

  int _rowNumber(String rowXml) =>
      int.parse(RegExp(r'\br="(\d+)"').firstMatch(rowXml)![1]!);

  String withEdits() => xml.replaceAllMapped(_rowRe, (m) {
    final r = _rowNumber(m[0]!);
    return edits.containsKey(r) ? edits[r]!.toXmlString() : m[0]!;
  });

  /// The sheet XML with rows [skip] removed, for comparing everything else.
  String withoutRows(Set<int> skip) => xml.replaceAllMapped(
    _rowRe,
    (m) => skip.contains(_rowNumber(m[0]!)) ? '' : m[0]!,
  );
}

class _Cell {
  const _Cell.text(this.value) : isText = true;
  const _Cell.number(this.value) : isText = false;
  final String value;
  final bool isText;
}

// ---------------------------------------------------------------- helpers

Set<String> _headerParts(String h) => {
  for (final p in h.toLowerCase().split(RegExp(r'\n| / ')))
    if (p.trim().isNotEmpty) p.trim().replaceAll(RegExp(r'\s+'), ' '),
};

int _colIndex(String ref) {
  var n = 0;
  for (final u in ref.toUpperCase().codeUnits) {
    if (u < 65 || u > 90) break;
    n = n * 26 + u - 64;
  }
  return n;
}

String _colLetters(int n) {
  var s = '';
  for (; n > 0; n = (n - 1) ~/ 26) {
    s = String.fromCharCode(65 + (n - 1) % 26) + s;
  }
  return s;
}

/// Exact decimal text (`95.5`, `-1.2E-2`, `99.999999999999986`) × 10^[scale],
/// rounded half away from zero; null if not a number.
int? _toScaled(String text, int scale) {
  final m = RegExp(r'^\s*([+-]?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?\s*$')
      .firstMatch(text);
  if (m == null || '${m[2]}${m[3] ?? ''}'.isEmpty) return null;
  final digits = BigInt.parse('${m[2]}${m[3] ?? ''}');
  final shift = scale - (m[3]?.length ?? 0) + int.parse(m[4] ?? '0');
  BigInt v;
  if (shift >= 0) {
    v = digits * BigInt.from(10).pow(shift);
  } else {
    final d = BigInt.from(10).pow(-shift);
    v = (digits * BigInt.two + d) ~/ (d * BigInt.two);
  }
  return (m[1] == '-' ? -v : v).toInt();
}

/// `300, 4` → `0.03`; `250, 2` → `2.5`: exact, no trailing zeros.
String _scaledToPlain(int v, int scale) {
  final s = v.toString().padLeft(scale + 1, '0');
  final frac = s.substring(s.length - scale).replaceAll(RegExp(r'0+$'), '');
  final whole = s.substring(0, s.length - scale);
  return frac.isEmpty ? whole : '$whole.$frac';
}

/// Drops characters XML 1.0 forbids (from e-mail text) and keeps Excel's cell limit.
String _xmlSafe(String s) {
  final clean = s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F￾￿]'), '');
  return clean.length > 32767 ? clean.substring(0, 32767) : clean;
}
