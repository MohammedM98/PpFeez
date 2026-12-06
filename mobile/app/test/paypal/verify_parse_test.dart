// Ported from src-tauri/crates/core/tests/mail_verify_parse.rs and real_il.rs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/mail/imap_source.dart';
import 'package:ppfeez_mobile/mail/ingest.dart';
import 'package:ppfeez_mobile/mail/verify.dart';
import 'package:ppfeez_mobile/paypal/domains.dart';
import 'package:ppfeez_mobile/paypal/paypal.dart';

import '../mail/fixtures.dart';

final builtin = DomainSet();

ParsedTransaction parsed(String name, [DomainSet? d, DateTime? now]) {
  final r = evaluate(load(name, now), d ?? builtin);
  expect(r.status, 'parsed', reason: '$name: ${r.reason}');
  return r.txn!;
}

void main() {
  test('accepts PayPal with DKIM pass', () {
    final e = load('payment_received_basic.eml');
    expect(e.fromAddr, 'service@paypal.com');
    expect(e.authResults, startsWith('mx.google.com;'));
    expect(verify(e.fromAddr, e.authResults, builtin), Verdict.ok);
    expect(
      isPaypalAddress('service@intl.paypal.com', builtin),
      isTrue,
      reason: 'subdomains',
    );
    expect(isPaypalAddress('<member@mail.paypal.co.il>', builtin), isTrue);
    expect(
      isPaypalAddress('service@paypal.com.evil.example', builtin),
      isFalse,
    );
    expect(isPaypalAddress('service@notpaypal.com', builtin), isFalse);
  });

  test('rejects a spoofed display name', () {
    final e = load('spoofed_display_name.eml');
    expect(e.fromAddr, 'attacker@evil.example');
    final r = evaluate(e, builtin);
    expect((r.status, r.reason, r.txn), ('ignored', 'not_paypal_sender', null));
  });

  test('rejects a DKIM failure', () {
    final e = load('dkim_fail.eml');
    expect(verify(e.fromAddr, e.authResults, builtin), Verdict.dkimFail);
    expect(evaluate(e, builtin).reason, 'dkim_fail');
  });

  test('ignores planted lower Authentication-Results', () {
    final e = load('planted_auth_header.eml');
    expect(e.authResults, contains('evil.example'));
    expect(verify(e.fromAddr, e.authResults, builtin), Verdict.dkimFail);
  });

  test('Authentication-Results edge cases', () {
    Verdict v(String? ar) => verify('service@paypal.com', ar, builtin);
    expect(v(null), Verdict.noAuthResults);
    expect(
      v('evil.example; dkim=pass header.i=@paypal.com'),
      Verdict.noAuthResults,
    );
    expect(v('mx.google.com; dkim=pass header.d=paypal.com'), Verdict.ok);
    expect(
      verify(
        'service@e.paypal.com',
        'mx.google.com;\r\n dkim=pass (2048-bit key) header.i=@e.paypal.com',
        builtin,
      ),
      Verdict.ok,
    );
    expect(
      v('mx.google.com; dkim=pass header.i=@paypal.com.evil.example'),
      Verdict.dkimFail,
    );
    expect(
      v(
        'mx.google.com; dkim=neutral (body hash did not verify) header.i=@paypal.com',
      ),
      Verdict.dkimFail,
    );
    expect(
      v(
        'mx.google.com; spf=pass (comment dkim=pass header.i=@paypal.com) smtp.mailfrom=x',
      ),
      Verdict.dkimFail,
      reason: 'text inside comments does not count',
    );
  });

  test('payment, basic HTML', () {
    final t = parsed('payment_received_basic.eml');
    expect(t.kind, TxnKind.received);
    expect(t.paypalTxnId, '9AB12345CD6789012');
    expect((t.grossMinor, t.currency, t.feeMinor), (10000, 'USD', null));
    expect(t.payerName, 'John Doe');
    expect(t.payerEmail, 'john.doe@example.com');
    expect(t.payerNote, 'For Ahmed – order #12');
    // Date-only "Nov 20, 2026" on the reception day keeps the reception time.
    expect(t.occurredAt, DateTime.utc(2026, 11, 20, 22, 22, 1));
  });

  test('payment with fee, EUR text', () {
    final t = parsed('payment_received_with_fee.eml');
    expect(t.paypalTxnId, '3KL45678MN9012345');
    expect((t.grossMinor, t.currency, t.feeMinor), (5000, 'EUR', 205));
    expect(t.payerName, 'Maria Rossi');
    expect(t.payerEmail, 'maria.rossi@example.org');
    expect(t.payerNote, 'Rent share November');
    expect(t.occurredAt, DateTime.utc(2026, 11, 21, 8, 5, 12));
  });

  test('payment in JPY', () {
    final t = parsed('payment_received_jpy.eml');
    expect((t.grossMinor, t.currency), (5000, 'JPY'));
    expect(t.payerName, 'Taro Yamada');
    expect(t.paypalTxnId, '5JP00000AB1234567');
  });

  test('fee from net with dot thousands', () {
    final t = parsed('payment_received_eur_net.eml');
    expect((t.grossMinor, t.currency), (123456, 'EUR'));
    expect(t.feeMinor, 123456 - 118023);
    expect(t.payerName, 'Hans Muller');
    expect(t.payerEmail, 'hans.muller@example.net');
  });

  test('partial refund keeps the original id', () {
    final t = parsed('refund_sent_partial.eml');
    expect(t.kind, TxnKind.refund);
    expect(t.paypalTxnId, '7RF98765QP4321098');
    expect(t.relatedTxnId, '9AB12345CD6789012');
    expect((t.grossMinor, t.currency), (4000, 'USD'));
    expect(t.payerName, 'John Doe');
  });

  test('chargeback reversal keeps the original id', () {
    final t = parsed('reversal_chargeback.eml');
    expect(t.kind, TxnKind.reversal);
    expect(t.paypalTxnId, 'REV-PP-D-123456');
    expect(t.relatedTxnId, '9AB12345CD6789012');
    expect(t.grossMinor, 10000);
    expect(t.payerNote, 'Unauthorized transaction');
  });

  test('mobile: "You sent a payment" is a sent transaction to the payee', () {
    final r = evaluate(load('payment_sent_ignored.eml'), builtin);
    expect(r.parser, 'paypal_sent_en');
    final t = r.txn!;
    expect(t.kind, TxnKind.sent);
    expect(
      (t.paypalTxnId, t.grossMinor, t.currency),
      ('4SENT234567890123', 2000, 'USD'),
    );
    expect(t.payerName, 'Example Shop');
    expect(t.event, Event.normal);
  });

  test('a non-financial email is ignored', () {
    final r = evaluate(load('non_financial_login.eml'), builtin);
    expect((r.status, r.reason), ('ignored', 'not_transactional'));
  });

  test('a missing required field fails with the field name', () {
    final r = evaluate(load('payment_missing_txn_id.eml'), builtin);
    expect(
      (r.status, r.reason, r.parser),
      ('failed', 'missing_field:paypal_txn_id', 'paypal_payment_en'),
    );
  });

  test('unknown financial emails fail', () {
    final now = DateTime.utc(2026, 11, 28);
    expect(
      parseEmail(
        ParsedEmail(
          'Money is on hold: payment received',
          'service@paypal.com',
          now,
          bodyText: 'x',
        ),
      ),
      isA<Failed>(),
    );
    expect(
      parseEmail(
        ParsedEmail(
          'Your refund request was reversed by money order',
          'service@paypal.com',
          now,
          bodyText: 'x',
        ),
      ),
      isA<Failed>(),
    );
  });

  test('htmlToText drops scripts and breaks blocks', () {
    final t = htmlToText(
      '<html><head><title>T</title></head><body><p>A <b>bold</b></p>'
      '<script>x()</script><table><tr><td>K</td><td>V</td></tr></table></body></html>',
    );
    expect(t.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty), [
      'A bold',
      'K',
      'V',
    ]);
  });

  test('every older fixture has an expected outcome', () {
    var n = 0;
    const newer = [
      'en_',
      'he_',
      'ar_',
      'tr_',
      'generic_',
      'spoof_',
      'unknown_',
      'real_',
    ];
    for (final f in Directory('test/fixtures/emails').listSync()) {
      final name = f.uri.pathSegments.last;
      if (!name.endsWith('.eml') || newer.any(name.startsWith)) continue;
      n++;
      final expected =
          name.startsWith('payment_received') ||
              name.startsWith('refund') ||
              name.startsWith('reversal') ||
              name ==
                  'payment_sent_ignored.eml' // mobile keeps sent payments
          ? 'parsed'
          : name.startsWith('payment_missing')
          ? 'failed'
          : 'ignored';
      expect(evaluate(load(name), builtin).status, expected, reason: name);
    }
    expect(n, greaterThanOrEqualTo(12));
  });

  test('IMAP dates use English months', () {
    expect(imapDate(DateTime(2026, 11, 1)), '1-Nov-2026');
    expect(imapDate(DateTime(2026, 1, 31)), '31-Jan-2026');
  });

  test('real Israeli emails parse with the payer name (redacted)', () {
    final now = DateTime.utc(2026, 11, 25);
    final cases = [
      (
        'real_il_goods_fee.eml',
        '9TS7001002003004A',
        10000,
        673,
        'Rami Nasser',
        DateTime.utc(2026, 11, 24, 8, 47, 15),
      ),
      (
        'real_il_shipping_il.eml',
        '55667788KL990011B',
        54600,
        2226,
        'Yusuf Khalil',
        DateTime.utc(2026, 11, 23, 20, 34),
      ),
      // "Transaction date 24 November 2026" (Israel) received 23 Nov 23:40 UTC.
      (
        'real_il_shipping_au.eml',
        '7XY300400500600QC',
        900,
        93,
        'Emma Clarke',
        DateTime.utc(2026, 11, 23, 23, 40, 27),
      ),
    ];
    for (final (file, txn, gross, fee, payer, at) in cases) {
      final r = evaluate(load(file, now), builtin);
      expect(
        (r.status, r.parser),
        ('parsed', 'paypal_payment_en'),
        reason: file,
      );
      final t = r.txn!;
      expect(
        (t.kind, t.event, t.paypalTxnId),
        (TxnKind.received, Event.normal, txn),
        reason: file,
      );
      expect(
        (t.grossMinor, t.currency, t.feeMinor),
        (gross, 'USD', fee),
        reason: file,
      );
      // The payer, never the account owner greeted at the top.
      expect(t.payerName, payer, reason: file);
      expect((t.payerEmail, t.payerNote), (null, null), reason: file);
      expect(t.occurredAt, at, reason: file);
      expect(t.needsReview, isFalse, reason: file);
    }
  });

  test('the Gmail message id is kept in hex', () {
    final m = mime(fixture('payment_received_basic.eml'))
      ..xGmMsgid = 0x1a222570b7b82a52;
    expect(extract(m, 'x', DateTime.utc(2026))!.gmMsgid, '1a222570b7b82a52');
  });
}
