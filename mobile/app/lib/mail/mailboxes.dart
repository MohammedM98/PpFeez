// Gmail accounts (SPEC §8.8): add with an app password, test the connection, delete.
// The password lives only in secure storage under `ppfeez:mailbox:{id}`.
import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/database.dart';
import '../l10n/strings_ar.dart';
import 'imap_source.dart';
import 'mail.dart';
import 'pull.dart' show mailboxKey;

/// Gmail shows app passwords as four groups of four letters; spaces are not part of it.
String normalizePassword(String p) => p.replaceAll(RegExp(r'\s'), '');

String _validEmail(String email) {
  final e = email.trim().toLowerCase();
  final at = e.indexOf('@');
  final ok =
      at > 0 &&
      at == e.lastIndexOf('@') &&
      e.substring(at + 1).contains('.') &&
      !e.substring(at + 1).startsWith('.') &&
      !e.contains(' ');
  if (!ok) throw const MailException('validation', S.mailInvalidEmail);
  return e;
}

class MailboxService {
  MailboxService(this.db, this.secrets, {MailConnector? connect})
    : _connect = connect ?? ImapMailSource.connect;

  final AppDatabase db;
  final FlutterSecureStorage secrets;
  final MailConnector _connect;

  Stream<List<Mailboxe>> watchAll() => (db.select(
    db.mailboxes,
  )..orderBy([(m) => OrderingTerm(expression: m.id)])).watch();

  /// Log in and list folders; throws [MailException] (offline, auth_failed, imap_disabled,
  /// connection). Used before saving (onboarding) and from the settings screen.
  Future<void> testConnection(
    String email,
    String password, {
    String host = defaultHost,
    int port = defaultPort,
  }) async {
    final s = await _connect(
      host,
      port,
      _validEmail(email),
      normalizePassword(password),
    );
    try {
      await s.folderCount();
    } finally {
      await s.logout();
    }
  }

  /// Test with the stored password of mailbox [id].
  Future<void> testSaved(int id) async {
    final mb = await _get(id);
    final pw = await secrets.read(key: mailboxKey(id));
    if (pw == null) throw const MailException('auth_failed', S.mailNoPassword);
    await testConnection(mb.email, pw, host: mb.imapHost, port: mb.port);
  }

  /// Adds the account (without connecting; call [testConnection] first) and returns its id.
  Future<int> add({
    required String label,
    required String email,
    required String password,
  }) async {
    final l = label.trim();
    if (l.isEmpty) throw const MailException('validation', S.mailLabelRequired);
    final e = _validEmail(email);
    final pw = normalizePassword(password);
    if (pw.isEmpty) {
      throw const MailException('validation', S.mailPasswordRequired);
    }
    final dup = await (db.select(
      db.mailboxes,
    )..where((m) => m.email.equals(e))).getSingleOrNull();
    if (dup != null) throw const MailException('validation', S.mailEmailExists);
    final id = await db
        .into(db.mailboxes)
        .insert(MailboxesCompanion.insert(label: l, email: e));
    try {
      await secrets.write(key: mailboxKey(id), value: pw);
    } catch (_) {
      await (db.delete(db.mailboxes)..where((m) => m.id.equals(id))).go();
      rethrow;
    }
    return id;
  }

  Future<void> setPassword(int id, String password) async {
    await _get(id);
    final pw = normalizePassword(password);
    if (pw.isEmpty) {
      throw const MailException('validation', S.mailPasswordRequired);
    }
    await secrets.write(key: mailboxKey(id), value: pw);
  }

  /// Deletes the account, its stored emails and its password. Transactions stay (they
  /// are the owner's records); they only lose the link to their original email.
  Future<void> delete(int id) async {
    await db.transaction(() async {
      final raw = db.selectOnly(db.rawEmails)
        ..addColumns([db.rawEmails.id])
        ..where(db.rawEmails.mailboxId.equals(id));
      await (db.update(db.transactions)
            ..where((t) => t.rawEmailId.isInQuery(raw)))
          .write(const TransactionsCompanion(rawEmailId: Value(null)));
      await (db.delete(
        db.rawEmails,
      )..where((r) => r.mailboxId.equals(id))).go();
      await (db.delete(db.mailboxes)..where((m) => m.id.equals(id))).go();
    });
    await secrets.delete(key: mailboxKey(id));
  }

  Future<Mailboxe> _get(int id) async =>
      await (db.select(
        db.mailboxes,
      )..where((m) => m.id.equals(id))).getSingleOrNull() ??
      (throw const MailException('connection', S.mailNotFound));
}
