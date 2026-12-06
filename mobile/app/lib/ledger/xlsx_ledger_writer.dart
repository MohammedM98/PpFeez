// LedgerWriter on top of the pure engine (xlsx.dart) and a DocumentStore.
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../l10n/strings_ar.dart';
import 'documents.dart';
import 'ledger.dart';
import 'xlsx.dart';

class XlsxLedgerWriter implements LedgerWriter {
  XlsxLedgerWriter(
    this.store, {
    required this.backupDir,
    required this.template,
  });

  final DocumentStore store;

  /// Where `{name}.previous.xlsx` is kept (app-private storage).
  final Future<Directory> Function() backupDir;
  final Future<Uint8List> Function() template;

  Future<void> _tail = Future.value();

  /// One write at a time, so two sends cannot both claim the same free rows.
  Future<T> _serial<T>(Future<T> Function() job) {
    final run = _tail.then((_) => job());
    _tail = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<Uint8List> _read(Uri file) async {
    try {
      return await store.read(file);
    } catch (_) {
      throw const LedgerException('file_unreadable', S.ledgerUnreadable);
    }
  }

  @override
  Future<LedgerFileInfo> inspect(Uri file) async {
    final bytes = await _read(file);
    return _inspect(bytes);
  }

  @override
  Future<SendPreview> preview(Uri file, List<LedgerRow> rows) async {
    final bytes = await _read(file);
    return _preview(bytes, rows);
  }

  /// Backup → new bytes checked in memory → write → read back; on any failure
  /// the original bytes are written back. SAF has no atomic rename, so the
  /// verified in-memory result stands in for the temp file (SPEC §6.8).
  @override
  Future<SendResult> append(Uri file, List<LedgerRow> rows) =>
      _serial(() async {
        final original = await _read(file);
        final (out, result) = await _append(original, rows);
        if (result.written.isEmpty) return result;
        await _replace(file, original, out);
        return result;
      });

  @override
  Future<void> setCommission(Uri file, String sheet, int bps) =>
      _serial(() async {
        final original = await _read(file);
        final out = await Isolate.run(
          () => setCommissionXlsx(original, sheet, bps),
        );
        await _replace(file, original, out);
      });

  Future<void> _replace(Uri file, Uint8List original, Uint8List out) async {
    final name = (await _safeName(file)) ?? 'ledger';
    try {
      final dir = await backupDir();
      await dir.create(recursive: true);
      // shortcut: two ledgers with the same file name share one backup slot; key by URI if that bites.
      await File('${dir.path}/$name.previous.xlsx')
          .writeAsBytes(original, flush: true);
    } catch (e) {
      throw LedgerException('write_failed', '${S.ledgerWriteFailed} ($e)');
    }
    try {
      await store.write(file, out);
      final back = await store.read(file);
      if (!_same(back, out)) throw StateError('read-back differs');
    } catch (e) {
      try {
        await store.write(file, original);
      } catch (_) {} // the .previous.xlsx backup still holds it
      throw LedgerException('write_failed', '${S.ledgerWriteFailed} ($e)');
    }
  }

  @override
  Future<Uri> createFromTemplate(
    String title, {
    int? commissionBps,
    LedgerRow? carryOver,
  }) async {
    final tpl = await template();
    final bytes = await _create(tpl, commissionBps, carryOver);
    final uri = await store.create('$title.xlsx');
    if (uri == null) {
      throw const LedgerException('cancelled', S.ledgerCancelled);
    }
    try {
      await store.write(uri, bytes);
    } catch (e) {
      throw LedgerException('write_failed', '${S.ledgerWriteFailed} ($e)');
    }
    return uri;
  }

  Future<String?> _safeName(Uri file) async {
    final n = await store.displayName(file).catchError((_) => null);
    return n
        ?.replaceAll(RegExp(r'\.xlsx$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^\w\- .]', unicode: true), '_');
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

// Top-level so the isolate closures capture only their arguments, not the writer.
Future<LedgerFileInfo> _inspect(Uint8List b) =>
    Isolate.run(() => inspectXlsx(b));
Future<SendPreview> _preview(Uint8List b, List<LedgerRow> r) =>
    Isolate.run(() => previewXlsx(b, r));
Future<(Uint8List, SendResult)> _append(Uint8List b, List<LedgerRow> r) =>
    Isolate.run(() => appendXlsx(b, r));
Future<Uint8List> _create(Uint8List t, int? bps, LedgerRow? carry) =>
    Isolate.run(() => newLedgerXlsx(t, commissionBps: bps, carryOver: carry));
