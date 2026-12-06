import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';

/// The app's one database. Tests override it with `AppDatabase(NativeDatabase.memory())`.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
