import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/data/backup.dart';
import 'package:ppfeez_mobile/data/database.dart';

void main() {
  late Directory tmp;
  setUp(() async => tmp = await Directory.systemTemp.createTemp('backup'));
  tearDown(() => tmp.delete(recursive: true));

  Future<AppDatabase> withData(String name) async {
    final db = AppDatabase(NativeDatabase.memory());
    final c = await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: name, createdAt: 'now'));
    await db
        .into(db.ledgerFiles)
        .insert(
          LedgerFilesCompanion.insert(
            title: name,
            uri: 'content://x/$name',
            displayPath: '$name.xlsx',
            customerId: Value(c),
          ),
        );
    await db
        .into(db.settings)
        .insert(SettingsCompanion.insert(key: 'k', value: name));
    return db;
  }

  test('export then import replaces every row', () async {
    final a = await withData('A'), b = await withData('B');
    addTearDown(a.close);
    addTearDown(b.close);
    final path = '${tmp.path}/a.sqlite';
    await exportDatabase(a, path);
    await exportDatabase(a, path); // an existing file is replaced
    await importDatabase(b, path);
    expect((await b.select(b.customers).get()).map((c) => c.name), ['A']);
    expect((await b.select(b.ledgerFiles).get()).single.title, 'A');
    expect((await b.select(b.settings).get()).single.value, 'A');
  });

  test('a file that is not a backup changes nothing', () async {
    final b = await withData('B');
    addTearDown(b.close);
    final junk = File('${tmp.path}/junk.sqlite')..writeAsStringSync('hello');
    await expectLater(
      importDatabase(b, junk.path),
      throwsA(isA<BackupException>()),
    );
    expect((await b.select(b.customers).get()).single.name, 'B');
  });
}
