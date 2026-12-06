// Ledger files on the phone: Storage Access Framework with persistable read+write
// permission, through the small Kotlin channel in MainActivity.kt (SPEC §2, §6.8).
import 'package:flutter/services.dart';

abstract interface class DocumentStore {
  Future<Uint8List> read(Uri file);
  Future<void> write(Uri file, Uint8List bytes);
  Future<String?> displayName(Uri file);

  /// Lets the owner pick an existing .xlsx; null if cancelled.
  Future<Uri?> pickExisting();

  /// Lets the owner choose where to save a new file named [fileName]; null if cancelled.
  Future<Uri?> create(String fileName);
}

class SafDocumentStore implements DocumentStore {
  const SafDocumentStore();
  static const _ch = MethodChannel('ppfeez/saf');

  @override
  Future<Uint8List> read(Uri file) async =>
      (await _ch.invokeMethod<Uint8List>('read', {'uri': '$file'}))!;

  @override
  Future<void> write(Uri file, Uint8List bytes) =>
      _ch.invokeMethod<void>('write', {'uri': '$file', 'bytes': bytes});

  @override
  Future<String?> displayName(Uri file) =>
      _ch.invokeMethod<String>('name', {'uri': '$file'});

  @override
  Future<Uri?> pickExisting() async =>
      _uri(await _ch.invokeMethod<String>('pick'));

  @override
  Future<Uri?> create(String fileName) async =>
      _uri(await _ch.invokeMethod<String>('create', {'name': fileName}));

  static Uri? _uri(String? s) => s == null ? null : Uri.parse(s);
}
