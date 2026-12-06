// The IMAP side of a pull, behind a small interface so tests can serve `.eml` fixtures.
// The real source talks to Gmail over TLS, read-only (EXAMINE + BODY.PEEK[]).
import 'dart:async';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart' hide MailException;

import '../l10n/strings_ar.dart';
import 'mail.dart';

const defaultHost = 'imap.gmail.com';
const defaultPort = 993;
const defaultFolder = '[Gmail]/All Mail';

abstract interface class MailSource {
  /// Number of folders visible to the account ("test connection").
  Future<int> folderCount();

  /// Open [folder] read-only and return its UIDVALIDITY.
  Future<int> examine(String folder);

  /// `UID SEARCH {fromQuery}`, only UIDs above [afterUid] when given, or only messages
  /// in the server days [since] ≤ day < [before]. Ascending.
  Future<List<int>> search(
    String fromQuery, {
    int? afterUid,
    DateTime? since,
    DateTime? before,
  });

  /// Full messages (`BODY.PEEK[]`, never marks them read) with uid and X-GM-MSGID.
  Future<List<MimeMessage>> fetch(List<int> uids);

  Future<void> logout();
}

typedef MailConnector = Future<MailSource> Function(
  String host,
  int port,
  String email,
  String password,
);

/// IMAP date `d-Mon-yyyy` with English month names, independent of the locale.
String imapDate(DateTime d) {
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day}-${m[d.month - 1]}-${d.year}';
}

/// Map a network or server error to a [MailException] with an Arabic message.
MailException mailError(Object e) {
  if (e is MailException) return e;
  if (e is SocketException) {
    return const MailException('offline', S.mailOffline);
  }
  final text = (e is ImapException ? e.message ?? '' : '$e').toLowerCase();
  if (text.contains('not enabled for imap') ||
      text.contains('imap access is disabled') ||
      text.contains('imap is disabled')) {
    return const MailException('imap_disabled', S.mailImapDisabled);
  }
  if (text.contains('authenticationfailed') ||
      text.contains('invalid credentials') ||
      text.contains('application-specific password') ||
      text.contains('web login required') ||
      text.contains('login failed')) {
    return const MailException('auth_failed', S.mailAuthFailed);
  }
  return const MailException('connection', S.mailConnection);
}

Future<T> _guard<T>(Future<T> Function() f) async {
  try {
    return await f();
  } on Object catch (e) {
    if (e is Error) rethrow; // programming errors stay visible
    throw mailError(e);
  }
}

class ImapMailSource implements MailSource {
  ImapMailSource._(this._c);
  final ImapClient _c;
  List<Mailbox>? _boxes;

  static Future<MailSource> connect(
    String host,
    int port,
    String email,
    String password,
  ) => _guard(() async {
    // TLS with the platform's certificate checks; no bypass (SPEC §11).
    final c = ImapClient(defaultResponseTimeout: const Duration(seconds: 60));
    try {
      await c.connectToServer(host, port, isSecure: true);
      await c.login(email, password);
    } catch (_) {
      unawaited(c.disconnect().catchError((_) {}));
      rethrow;
    }
    return ImapMailSource._(c);
  });

  Future<List<Mailbox>> _list() async =>
      _boxes ??= await _c.listMailboxes(recursive: true);

  @override
  Future<int> folderCount() => _guard(() async => (await _list()).length);

  @override
  Future<int> examine(String folder) => _guard(() async {
    final boxes = await _list();
    // Gmail localizes "[Gmail]/All Mail" to the account's language: find it by its flag.
    final box =
        boxes.where((b) => b.encodedPath == folder).firstOrNull ??
        (folder == defaultFolder
            ? boxes.where((b) => b.hasFlag(MailboxFlag.all)).firstOrNull
            : null);
    if (box == null) {
      throw const MailException('connection', S.mailFolderMissing);
    }
    return (await _c.examineMailbox(box)).uidValidity ?? 0;
  });

  @override
  Future<List<int>> search(
    String fromQuery, {
    int? afterUid,
    DateTime? since,
    DateTime? before,
  }) => _guard(() async {
    final r = await _c.uidSearchMessages(
      searchCriteria: searchCriteria(fromQuery, afterUid, since, before),
    );
    // `UID n:*` always matches the last message, even below n.
    return (r.matchingSequence?.toList() ?? [])
        .where((u) => afterUid == null || u > afterUid)
        .toList()
      ..sort();
  });

  @override
  Future<List<MimeMessage>> fetch(List<int> uids) => _guard(() async {
    if (uids.isEmpty) return [];
    final gm = _c.serverInfo.supports('X-GM-EXT-1') ? ' X-GM-MSGID' : '';
    final r = await _c.uidFetchMessages(
      MessageSequence.fromIds(uids, isUid: true),
      '(UID$gm BODY.PEEK[])',
    );
    return r.messages..sort((a, b) => (a.uid ?? 0).compareTo(b.uid ?? 0));
  });

  @override
  Future<void> logout() async {
    try {
      await _c.logout();
      await _c.disconnect();
    } catch (_) {} // already disconnected: nothing to clean up
  }
}

/// The `UID SEARCH` text sent to Gmail.
String searchCriteria(
  String fromQuery,
  int? afterUid,
  DateTime? since,
  DateTime? before,
) => [
  if (afterUid != null) 'UID ${afterUid + 1}:*',
  fromQuery,
  if (since != null) 'SINCE ${imapDate(since)}',
  if (before != null) 'BEFORE ${imapDate(before)}',
].join(' ');
