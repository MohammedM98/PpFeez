// Backup of the phone's database to a file the owner keeps (SPEC §11: app
// passwords stay in secure storage and are never in a backup).
import 'dart:io';

import 'package:drift/drift.dart';

import 'database.dart';

/// Tables in foreign-key order: parents first.
const _tables = [
  'mailboxes',
  'raw_emails',
  'customers',
  'transactions',
  'ledger_files',
  'file_items',
  'payments',
  'settings',
  'audit_log',
];

/// A consistent copy of the whole database at [path] (replaced if it exists).
Future<void> exportDatabase(AppDatabase db, String path) async {
  final f = File(path);
  // VACUUM INTO refuses an existing file.
  if (await f.exists()) await f.delete();
  await db.customStatement('VACUUM INTO ?', [path]);
}

class BackupException implements Exception {
  const BackupException(this.reason);
  final String reason;
  @override
  String toString() => 'BackupException: $reason';
}

/// Replaces every row with the backup's, in one transaction: on any error
/// nothing changes. Throws [BackupException] for a file that is not a backup
/// of this app's schema.
Future<void> importDatabase(AppDatabase db, String path) async {
  final head = await File(path).openRead(0, 16).expand((b) => b).toList();
  if (String.fromCharCodes(head) != 'SQLite format 3\u0000') {
    throw const BackupException('not_sqlite');
  }
  await db.customStatement('ATTACH DATABASE ? AS bak', [path]);
  try {
    final v = await db.customSelect('PRAGMA bak.user_version').getSingle();
    if (v.data.values.first != db.schemaVersion) {
      throw const BackupException('schema');
    }
    await db.transaction(() async {
      for (final t in _tables.reversed) {
        await db.customStatement('DELETE FROM main.$t');
      }
      for (final t in _tables) {
        await db.customStatement('INSERT INTO main.$t SELECT * FROM bak.$t');
      }
    });
  } on BackupException {
    rethrow;
  } on Exception {
    throw const BackupException('unreadable');
  } finally {
    await db.customStatement('DETACH DATABASE bak');
  }
  db.notifyUpdates({for (final t in db.allTables) TableUpdate.onTable(t)});
}
