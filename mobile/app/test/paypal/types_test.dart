// Ported from src-tauri/crates/core/tests/paypal_types.rs (parser and domain parts; the
// pull parts are in test/mail/pull_test.dart).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/mail/ingest.dart';
import 'package:ppfeez_mobile/mail/verify.dart';
import 'package:ppfeez_mobile/paypal/domains.dart';
import 'package:ppfeez_mobile/paypal/paypal.dart';

import '../mail/fixtures.dart';

StoredEmail stored(String name) => load(name, DateTime.utc(2026, 11, 20));
final withTr = DomainSet(['paypal.com.tr']);
const events = {
  'normal': Event.normal,
  'echeck_pending': Event.pending,
  'echeck_cleared': Event.cleared,
  'on_hold': Event.onHold,
};

void main() {
  test('every type and language parses', () {
    final all = (jsonDecode(
      File('test/fixtures/emails/types_expected.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    for (final lang in ['en', 'he', 'ar', 'tr']) {
      expect(all.where((e) => e['lang'] == lang).length, 10, reason: lang);
    }
    for (final e in all) {
      final f = e['file'] as String;
      final r = evaluate(stored(f), withTr);
      expect(r.status, 'parsed', reason: '$f: ${r.reason}');
      expect(r.parser, endsWith('_${e['lang']}'), reason: f);
      final t = r.txn!;
      expect(
        t.kind.name,
        e['kind'] == 'payment' ? 'received' : e['kind'],
        reason: f,
      );
      expect(t.event, events[e['event']], reason: f);
      expect(t.paypalTxnId, e['txn'], reason: f);
      expect(
        (t.grossMinor, t.currency),
        (e['gross'], e['currency']),
        reason: f,
      );
      expect(t.feeMinor, e['fee'], reason: f);
      expect(t.relatedTxnId, e['related'], reason: f);
      if (e['payer'] != null) expect(t.payerName, e['payer'], reason: f);
      expect(t.needsReview, isFalse, reason: f);
    }
  });

  test('notes, dates and bidi marks', () {
    var t = evaluate(stored('he_friends.eml'), withTr).txn!;
    expect(t.payerNote, 'שכירות');
    expect(
      isoUtc(t.occurredAt),
      startsWith('2026-11-18'),
      reason: 'dd/mm/yyyy',
    );
    t = evaluate(stored('ar_friends.eml'), withTr).txn!;
    expect(t.payerNote, 'إيجار');
    t = evaluate(stored('tr_friends.eml'), withTr).txn!;
    expect(t.payerNote, 'Kira');
    expect(
      isoUtc(t.occurredAt),
      startsWith('2026-11-18'),
      reason: 'dd.mm.yyyy',
    );
    t = evaluate(stored('en_goods.eml'), withTr).txn!;
    expect(t.payerEmail, 'marco@example.org');
  });

  test('the generic parser catches unknown layouts for review', () {
    final r = evaluate(stored('generic_unknown_layout.eml'), DomainSet());
    expect(
      (r.status, r.parser, r.reason),
      ('parsed', 'paypal_generic', 'generic_parser'),
    );
    final t = r.txn!;
    expect(t.needsReview, isTrue);
    expect(
      (t.paypalTxnId, t.grossMinor, t.currency),
      ('5GEN0000000000001', 7700, 'USD'),
    );
    final now = DateTime.utc(2026);
    // No 17-character id: not a transaction.
    expect(
      parseEmail(
        ParsedEmail(
          'PayPal notice',
          'service@paypal.com',
          now,
          bodyText: r'Value: $77.00 USD',
        ),
      ),
      isA<Ignored>(),
    );
    final f = parseEmail(
      ParsedEmail(
        'Payment notice',
        'service@paypal.com',
        now,
        bodyText: r'Value: $77.00 USD',
      ),
    );
    expect((f as Failed).reason, 'missing_field:paypal_txn_id');
    expect(f.parser, isNull);
  });

  test(
    'mobile: sent payments are kept, received refunds and receipts ignored',
    () {
      const body = 'Transaction ID: 1AB00000000000009\n\$20.00 USD';
      final now = DateTime.utc(2026);
      Outcome p(String subject) => parseEmail(
        ParsedEmail(subject, 'service@paypal.com', now, bodyText: body),
      );
      for (final (subject, payee) in [
        (r'You sent a payment of $20.00 USD to Shop', 'Shop'),
        ('שלחת תשלום לחנות', null),
        ('لقد أرسلت دفعة إلى متجر', 'متجر'),
        ('Ödeme gönderdiniz', null),
      ]) {
        final t = (p(subject) as Parsed).txn;
        expect(
          (t.kind, t.paypalTxnId, t.grossMinor, t.payerName),
          (TxnKind.sent, '1AB00000000000009', 2000, payee),
          reason: subject,
        );
      }
      for (final subject in [
        'You received a refund from Shop',
        'קיבלת החזר מחנות',
        'Geri ödeme aldınız',
        'Receipt for your payment',
      ]) {
        expect(
          (p(subject) as Ignored).reason,
          'not_transactional',
          reason: subject,
        );
      }
    },
  );

  test('mobile: "… is pending" and the status line', () {
    final now = DateTime.utc(2026);
    final t = (parseEmail(
      ParsedEmail(
        'Your payment from Ali is pending',
        'service@paypal.com',
        now,
        bodyText: 'Ali sent you \$50.00 USD\nStatus: Acceptance requested\nTransaction ID: 1AB00000000000010',
      ),
    ) as Parsed).txn;
    expect(
      (t.kind, t.event, t.grossMinor, t.payerName),
      (TxnKind.received, Event.pending, 5000, 'Ali'),
    );
    expect(t.messageStatus, 'Acceptance requested');
  });

  test('domains and spoofs', () {
    final d = DomainSet();
    Verdict v(String f, DomainSet set) {
      final s = stored(f);
      return verify(s.fromAddr, s.authResults, set);
    }

    expect(
      v('he_goods.eml', d),
      Verdict.ok,
      reason: 'paypal.co.il with header.d=paypal.co.il',
    );
    expect(
      v('spoof_lookalike_subdomain.eml', d),
      Verdict.notPaypalSender,
      reason: 'paypal.co.il.evil.com',
    );
    expect(
      v('spoof_hyphen_domain.eml', d),
      Verdict.notPaypalSender,
      reason: 'paypal-co-il.com',
    );
    expect(
      v('spoof_digit_one.eml', d),
      Verdict.notPaypalSender,
      reason: 'paypa1.com',
    );
    expect(
      v('spoof_display_name.eml', d),
      Verdict.notPaypalSender,
      reason: 'paypal.com in the display name',
    );
    expect(v('spoof_dkim_other_domain.eml', d), Verdict.dkimFail);
    expect(
      v('spoof_arc_only.eml', d),
      Verdict.noAuthResults,
      reason: 'ARC-Authentication-Results not trusted',
    );
    expect(v('tr_goods.eml', d), Verdict.unknownPaypalDomain);
    expect(v('unknown_paypal_de.eml', d), Verdict.unknownPaypalDomain);
    expect(
      v('tr_goods.eml', withTr),
      Verdict.ok,
      reason: 'extra domain from settings',
    );
    // Alignment: DKIM of the parent domain is fine, of a sibling approved domain is not.
    String ar(String dom) => 'mx.google.com; dkim=pass header.d=$dom';
    expect(
      verify('service@mail.paypal.co.il', ar('paypal.co.il'), d),
      Verdict.ok,
    );
    expect(
      verify('service@paypal.co.il', ar('paypal.com'), d),
      Verdict.dkimFail,
    );
    expect(
      verify('service@paypal.co.il', ar('mail.paypal.co.il'), d),
      Verdict.dkimFail,
    );
    expect(registrable('mail.paypal.co.il'), 'paypal.co.il');
    expect(isPaypalLike('service.paypal.com.tr'), isTrue);
    expect(isPaypalLike('paypal.co.il.evil.com'), isFalse);
    expect(isPaypalLike('paypal-co-il.com'), isFalse);
    expect(isPaypalLike('mypaypal.com'), isFalse);
  });

  test('IMAP query for one and several domains', () {
    expect(paypalFromQuery([]), 'FROM "paypal"');
    expect(
      paypalFromQuery(['paypal.com.tr']),
      'FROM "paypal"',
      reason: "already matched by 'paypal'",
    );
    expect(
      paypalFromQuery(['pp-mail.example']),
      'OR FROM "paypal" FROM "pp-mail.example"',
    );
    expect(
      paypalFromQuery(['a.example', 'b.example']),
      'OR OR FROM "paypal" FROM "a.example" FROM "b.example"',
    );
  });
}
