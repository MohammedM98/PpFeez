// App-wide providers shared by the feature sessions.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
