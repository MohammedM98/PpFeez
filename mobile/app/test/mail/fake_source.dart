// An in-memory IMAP mailbox for pull tests (no network).
import 'dart:typed_data';

import 'package:enough_mail/enough_mail.dart' hide MailException;
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/l10n/strings_ar.dart';
import 'package:ppfeez_mobile/mail/imap_source.dart';
import 'package:ppfeez_mobile/mail/mail.dart';

import 'fixtures.dart';

class FakeSource implements MailSource {
  final messages = <int, Uint8List>{};
  var uidValidity = 1;
  final searches = <int?>[];
  final dateSearches = <(DateTime, DateTime)>[];
  final fetchedBatches = <List<int>>[];
  int? failOnFetchCall;
  String password = 'abcdefgh';
  Object? connectError;
  var loggedOut = 0;

  Future<MailSource> connect(
    String host,
    int port,
    String email,
    String pw,
  ) async {
    if (connectError != null) {
      throw mailError(connectError!); // as ImapMailSource.connect
    }
    if (pw != password) {
      throw const MailException('auth_failed', S.mailAuthFailed);
    }
    return this;
  }

  @override
  Future<int> folderCount() async => 7;

  @override
  Future<int> examine(String folder) async => uidValidity;

  @override
  Future<List<int>> search(
    String q, {
    int? afterUid,
    DateTime? since,
    DateTime? before,
  }) async {
    expect(q, 'FROM "paypal"');
    if (since != null) {
      dateSearches.add((since, before!));
      return (messages.keys.where((u) {
        final d = mime(messages[u]!).decodeDate()!.toUtc();
        final day = DateTime.utc(d.year, d.month, d.day);
        return !day.isBefore(since) && day.isBefore(before);
      }).toList())..sort();
    }
    searches.add(afterUid);
    return (messages.keys
          .where((u) => afterUid == null || u > afterUid)
          .toList())
      ..sort();
  }

  @override
  Future<List<MimeMessage>> fetch(List<int> uids) async {
    fetchedBatches.add(uids);
    if (fetchedBatches.length == failOnFetchCall) {
      throw const MailException('connection', S.mailConnection);
    }
    return [
      for (final u in uids)
        mime(messages[u]!)
          ..uid = u
          ..xGmMsgid = 0x1a222570b7b80000 + u,
    ];
  }

  @override
  Future<void> logout() async => loggedOut++;
}
