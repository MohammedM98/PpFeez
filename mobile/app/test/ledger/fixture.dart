// Fake ledger data only (SPEC §6.10): no real names, e-mails or PayPal ids.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:ppfeez_mobile/ledger/documents.dart';
import 'package:ppfeez_mobile/ledger/ledger.dart';

Uint8List template() =>
    File('assets/templates/ledger_template.xlsx').readAsBytesSync();

var _id = 0;
LedgerRow row({
  String currency = 'USD',
  LedgerStatus status = LedgerStatus.completed,
  required int e,
  int? d,
  DateTime? date,
  String? txn,
  String name = 'Test Sender',
  String? method,
  String? network,
  String? wallet,
}) => LedgerRow(
  sheetCurrency: currency,
  date: date ?? DateTime.utc(2026, 12, 1, 10),
  name: name,
  grossMinor: d,
  amountUsdMinor: e,
  status: status,
  sourceKind: status == LedgerStatus.payment ? 'payment' : 'txn',
  sourceId: ++_id,
  txnId: txn,
  description: txn == null ? null : "You've got money",
  senderEmail: txn == null ? null : 'sender$_id@example.test',
  recipientEmail: txn == null ? null : 'me@example.test',
  paypalCurrency: txn == null ? null : currency,
  transferKey: txn == null ? null : 'me@example.test|$txn',
  messageId: txn == null
      ? null
      : '1a222570b7b8${_id.toString().padLeft(4, '0')}',
  method: method,
  network: network,
  payTxId: method == null ? null : 'faketx$_id',
  wallet: wallet,
);

/// One of each kind on the USD sheet, plus ILS and EUR transfers.
List<LedgerRow> mixedRows() => [
  row(
    e: 10000,
    d: 10350,
    txn: 'FAKE0000000000001',
    date: DateTime.utc(2026, 12, 2),
  ),
  row(e: 50, d: 52, txn: 'FAKE0000000000002', date: DateTime.utc(2026, 12, 3)),
  row(
    e: 3333,
    d: 3450,
    txn: 'FAKE0000000000003',
    date: DateTime.utc(2026, 12, 4),
  ),
  row(
    status: LedgerStatus.refunded,
    e: 2000,
    d: -2000,
    txn: 'FAKE0000000000004',
    date: DateTime.utc(2026, 12, 5),
  ),
  row(
    status: LedgerStatus.payment,
    e: 5000,
    name: 'payment',
    method: 'USDT',
    network: 'TRC20 (TRX)',
    wallet: 'TFakeWallet000',
    date: DateTime.utc(2026, 12, 6),
  ),
  row(
    status: LedgerStatus.sent,
    e: 1000,
    d: -1000,
    txn: 'FAKE0000000000005',
    date: DateTime.utc(2026, 12, 7),
  ),
  row(
    status: LedgerStatus.pending,
    e: 500,
    d: 520,
    txn: 'FAKE0000000000006',
    date: DateTime.utc(2026, 12, 8),
  ),
  row(
    status: LedgerStatus.failed,
    e: 700,
    d: 720,
    txn: 'FAKE0000000000007',
    date: DateTime.utc(2026, 12, 9),
  ),
  row(currency: 'ILS', e: 10000, d: 37000, txn: 'FAKE0000000000008'),
  row(currency: 'EUR', e: 10000, d: 9200, txn: 'FAKE0000000000009'),
];

LedgerRow carry(int e) => row(
  status: LedgerStatus.carriedBalance,
  e: e,
  name: 'رصيد مُرحّل',
  date: DateTime.utc(2026, 11, 30),
);

Map<String, Uint8List> unzip(Uint8List bytes) => {
  for (final f in ZipDecoder().decodeBytes(bytes).files)
    if (f.isFile) f.name: f.content,
};

String part(Uint8List xlsx, String name) => utf8.decode(unzip(xlsx)[name]!);

/// Raw XML of one cell, or null if absent.
String? cell(Uint8List xlsx, String sheetPart, String ref) =>
    RegExp('<c r="$ref"(?:[^>]*/>|[^>]*>.*?</c>)')
        .firstMatch(part(xlsx, sheetPart))?[0];

/// The sheet XML with the given rows removed (written independently of the engine).
String withoutRows(String xml, Set<int> rows) => xml.replaceAllMapped(
  RegExp(r'<row r="(\d+)"[^>]*?(?:/>|>[\s\S]*?</row>)'),
  (m) => rows.contains(int.parse(m[1]!)) ? '' : m[0]!,
);

/// An in-memory [DocumentStore] (stands in for the phone's files).
class MemStore implements DocumentStore {
  MemStore(this.files);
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
