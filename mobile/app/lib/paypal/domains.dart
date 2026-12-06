// PayPal sender domains (ported from paypal/domains.rs, desktop SPEC §5.6).
// 1. builtinDomains: PayPal's confirmed country domains (and their subdomains).
// 2. Domains the owner adds in settings.
// 3. Any other `paypal.<public suffix>` domain is an *unknown PayPal domain*: its mail is
//    kept as `ignored: unknown_paypal_domain` until the owner trusts it.

/// Confirmed from PayPal's own help pages (help138 per country names the sender address).
const builtinDomains = ['paypal.com', 'paypal.co.il', 'paypal.co.uk'];

/// The approved PayPal domains (layers 1 + 2).
class DomainSet {
  DomainSet([Iterable<String> extra = const []]) {
    for (final d in extra) {
      final n = d.trim().toLowerCase();
      if (n.isNotEmpty && !domains.contains(n)) domains.add(n);
    }
  }
  final domains = [...builtinDomains];

  bool isApproved(String domain) => domains.any((d) => isSameOrSub(domain, d));
}

String _clean(String d) => d.toLowerCase().replaceFirst(RegExp(r'\.+$'), '');

/// `domain == parent` or `domain` ends with `.parent`.
bool isSameOrSub(String domain, String parent) {
  final d = _clean(domain), p = _clean(parent);
  return d == p || d.endsWith('.$p');
}

const _secondLevel = {
  'com',
  'co',
  'org',
  'net',
  'gov',
  'edu',
  'ac',
  'ne',
  'or',
};

/// Registrable domain (eTLD+1): `mail.paypal.co.il` → `paypal.co.il`.
// shortcut: approximates the Public Suffix List (ccTLD with a com/co/org… second level);
// bundle the real PSL if a PayPal country domain is ever misjudged.
String? registrable(String domain) {
  final l = _clean(domain).split('.');
  if (l.length < 2 || l.any((x) => x.isEmpty)) return null;
  final n = l.length;
  final cc2 = n >= 3 && l[n - 1].length == 2 && _secondLevel.contains(l[n - 2]);
  return l.sublist(n - (cc2 ? 3 : 2)).join('.');
}

/// True when the registrable domain is exactly `paypal.<public suffix>`.
bool isPaypalLike(String domain) =>
    registrable(domain)?.startsWith('paypal.') ?? false;

/// The IMAP search key for PayPal candidates: `FROM "paypal"`, OR-ed with any extra
/// domain without "paypal". Acceptance happens in verification.
String paypalFromQuery(Iterable<String> extra) {
  var q = 'FROM "paypal"';
  for (final raw in extra) {
    final d = raw.trim().toLowerCase();
    if (d.isEmpty ||
        d.contains('paypal') ||
        d.contains('"') ||
        d.contains(r'\')) {
      continue;
    }
    q = 'OR $q FROM "$d"';
  }
  return q;
}
