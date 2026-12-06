// Find money amounts inside PayPal email text: `$1,234.56 USD`, `1.234,56 EUR`, `€50,00`,
// `USD 25.00`, `¥5,000 JPY`, `₪1,234.56 ILS`, `US$10.00`, `250 ש"ח`, `100 TL`.
// Ported from paypal/amount.rs; conversion goes through parseAmount.
import '../core/money.dart';
import 'paypal.dart' show stripBidi;

/// Currencies PayPal accepts (plus a few common regional ones).
const _codes = {
  'AUD',
  'BRL',
  'CAD',
  'CNY',
  'CZK',
  'DKK',
  'EUR',
  'HKD',
  'HUF',
  'ILS',
  'JPY', //
  'MYR', 'MXN', 'TWD', 'NZD', 'NOK', 'PHP', 'PLN', 'GBP', 'SGD', 'SEK', 'CHF',
  'THB', 'USD', 'TRY', 'RUB', 'INR', 'SAR', 'AED', 'KWD', 'QAR', 'EGP',
};

class FoundMoney {
  const FoundMoney(this.minor, this.currency, this.negative);
  final int minor;
  final String currency;
  final bool negative;
}

// Rust's \d is Unicode; Dart's is ASCII, so Arabic-Indic digits are listed explicitly.
const _d = r'[0-9٠-٩۰-۹]';
final _re = RegExp(
  r'(?<neg>[-−–]\s*)?'
  r'(?:(?<pre>[A-Z]{3})\s?)?'
  r'(?:US)?(?<sym>[$€£¥₺₪])?\s?'
  r'(?<neg2>[-−–]\s*)?'
  '(?<num>$_d{1,3}(?:[.,\\x20\\u00a0\\u202f]$_d{3})+(?:[.,]$_d{1,2})?|$_d+(?:[.,]$_d{1,2})?)'
  r'(?:\s?(?<sym2>[$€£¥₺₪]))?'
  r'(?:\s?(?<code>[A-Z]{3})\b)?',
);
final _wordRe = RegExp(r'\b(NIS|TL)\b');

/// Local currency words → ISO codes (`NIS`, `ש"ח`, `TL`).
String _normalize(String text) =>
    stripBidi(text)
        .replaceAll('ש"ח', 'ILS')
        .replaceAll('ש״ח', 'ILS')
        .replaceAll('שקלים', 'ILS')
        .replaceAllMapped(_wordRe, (m) => m[1] == 'NIS' ? 'ILS' : 'TRY');

/// All amounts in [text] that carry a currency (code or symbol), in order.
List<FoundMoney> findAll(String text) {
  final out = <FoundMoney>[];
  for (final m in _re.allMatches(_normalize(text))) {
    String? known(String? c) => c != null && _codes.contains(c) ? c : null;
    final code = known(m.namedGroup('code')) ?? known(m.namedGroup('pre'));
    final sym = m.namedGroup('sym') ?? m.namedGroup('sym2');
    final currency = code ?? (sym == null ? null : currencyFromSymbol(sym));
    if (currency == null) continue;
    final minor = parseAmount(m.namedGroup('num')!, currency);
    if (minor == null) continue;
    out.add(
      FoundMoney(
        minor,
        currency,
        m.namedGroup('neg') != null || m.namedGroup('neg2') != null,
      ),
    );
  }
  return out;
}

FoundMoney? findFirst(String text) {
  final all = findAll(text);
  return all.isEmpty ? null : all.first;
}
