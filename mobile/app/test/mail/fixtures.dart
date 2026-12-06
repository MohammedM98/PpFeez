import 'dart:io';
import 'dart:typed_data';

import 'package:enough_mail/enough_mail.dart' hide MailException;
import 'package:ppfeez_mobile/mail/ingest.dart';

/// Fixtures copied from src-tauri/crates/core/tests/fixtures/emails (fictional data),
/// with CRLF line ends as IMAP delivers them.
Uint8List fixture(String name) =>
    crlf(File('test/fixtures/emails/$name').readAsBytesSync());

Uint8List crlf(List<int> raw) {
  final out = <int>[];
  for (var i = 0; i < raw.length; i++) {
    if (raw[i] == 10 && (i == 0 || raw[i - 1] != 13)) out.add(13);
    out.add(raw[i]);
  }
  return Uint8List.fromList(out);
}

MimeMessage mime(Uint8List raw) => MimeMessage.parseFromData(raw);

StoredEmail load(String name, [DateTime? now]) => extract(
  mime(fixture(name)),
  'fallback',
  now ?? DateTime.utc(2026, 11, 28),
)!;

/// A synthetic verified PayPal payment email with a unique id (tests/pull.rs).
Uint8List paymentEml(
  int n, {
  String date = 'Fri, 20 Nov 2026 10:00:00 +0000',
}) => Uint8List.fromList(
  ('Authentication-Results: mx.google.com;\r\n       dkim=pass header.i=@paypal.com header.s=pp\r\n'
          'From: service@paypal.com\r\nTo: owner@example.com\r\nSubject: You\'ve got money\r\n'
          'Date: $date\r\nMessage-ID: <gen-$n@paypal.com>\r\nContent-Type: text/plain\r\n\r\n'
          'Customer $n sent you \$$n.00 USD\r\nTransaction ID: ${9000000000000000 + n}\r\n')
      .codeUnits,
);
