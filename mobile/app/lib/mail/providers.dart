// Riverpod wiring for Gmail (session 2 builds the screens on these).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/database.dart';
import '../data/providers.dart';
import 'mail.dart';
import 'mailboxes.dart';
import 'pull.dart';

final secureStorageProvider = Provider((ref) => const FlutterSecureStorage());

final mailboxServiceProvider = Provider(
  (ref) => MailboxService(
    ref.watch(databaseProvider),
    ref.watch(secureStorageProvider),
  ),
);

final mailPullerProvider = Provider<MailPuller>(
  (ref) => GmailPuller(
    ref.watch(databaseProvider),
    ref.watch(secureStorageProvider),
  ),
);

/// The Gmail accounts, live.
final mailboxesProvider = StreamProvider<List<Mailboxe>>(
  (ref) => ref.watch(mailboxServiceProvider).watchAll(),
);
