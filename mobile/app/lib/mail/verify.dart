// Sender verification before any parsing (ported from mail/verify.rs). Both must pass:
// 1. The domain of the actual From address (not the display name) is an approved PayPal
//    domain or a subdomain of one.
// 2. The top-most `Authentication-Results` header — the one Gmail's mx.google.com adds —
//    reports `dkim=pass` with header.d/header.i an approved PayPal domain aligned with the
//    From domain. Lower headers and ARC-Authentication-Results could come from the sender.
import '../paypal/domains.dart';

const googleAuthserv = 'mx.google.com';

enum Verdict {
  ok(null),
  notPaypalSender('not_paypal_sender'),
  noAuthResults('no_auth_results'),
  dkimFail('dkim_fail'),

  /// A `paypal.<suffix>` domain that is not approved yet, with valid DKIM.
  unknownPaypalDomain('unknown_paypal_domain');

  const Verdict(this.reason);
  final String? reason;
}

/// Domain part of an address (`service@paypal.co.il` → `paypal.co.il`).
String? addressDomain(String addr) {
  final a = addr.trim().replaceAll(RegExp(r'^<+|>+$'), '').toLowerCase();
  final at = a.lastIndexOf('@');
  if (at <= 0) return null;
  final domain = a.substring(at + 1);
  return domain.contains('.') ? domain.replaceFirst(RegExp(r'\.+$'), '') : null;
}

bool isPaypalAddress(String addr, DomainSet domains) {
  final d = addressDomain(addr);
  return d != null && domains.isApproved(d);
}

/// Unfold a header value and drop RFC 5322 comments `( ... )`.
String _normalize(String value) {
  final unfolded = value
      .split(RegExp(r'[\r\n]'))
      .map((s) => s.trim())
      .join(' ');
  final out = StringBuffer();
  var depth = 0;
  for (final ch in unfolded.split('')) {
    if (ch == '(') {
      depth++;
    } else if (ch == ')' && depth > 0) {
      depth--;
    } else if (depth == 0) {
      out.write(ch);
    }
  }
  return out.toString();
}

/// Signing domains of the `dkim=pass` results in Gmail's top-most header; null when the
/// header is missing or not from mx.google.com.
List<String>? dkimPassDomains(String? topMost) {
  if (topMost == null) return null;
  final parts = _normalize(topMost).split(';');
  final authserv = parts.first.trim().split(RegExp(r'\s+')).first.toLowerCase();
  if (authserv != googleAuthserv) return null;
  final out = <String>[];
  for (final clause in parts.skip(1)) {
    final tokens = clause
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty || tokens.first.toLowerCase() != 'dkim=pass') continue;
    for (final t in tokens.skip(1)) {
      final lower = t.toLowerCase();
      final v = lower.startsWith('header.d=')
          ? lower.substring(9)
          : lower.startsWith('header.i=')
          ? lower.substring(9)
          : null;
      if (v == null) continue;
      var d = v.replaceAll('"', '');
      d = d.substring(d.lastIndexOf('@') + 1).replaceFirst(RegExp(r'\.+$'), '');
      if (d.isNotEmpty) out.add(d);
    }
  }
  return out;
}

Verdict verify(String fromAddr, String? topAuthResults, DomainSet domains) {
  final fromDomain = addressDomain(fromAddr);
  if (fromDomain == null) return Verdict.notPaypalSender;
  final approved = domains.isApproved(fromDomain);
  if (!approved && !isPaypalLike(fromDomain)) return Verdict.notPaypalSender;
  final signers = dkimPassDomains(topAuthResults);
  if (signers == null) return Verdict.noAuthResults;
  // Alignment: the signing domain equals the From domain or is a parent of it.
  final aligned = signers.where((d) => isSameOrSub(fromDomain, d));
  if (approved) {
    return aligned.any(domains.isApproved) ? Verdict.ok : Verdict.dkimFail;
  }
  final reg = registrable(fromDomain);
  return aligned.any((d) => registrable(d) == reg)
      ? Verdict.unknownPaypalDomain
      : Verdict.dkimFail;
}
