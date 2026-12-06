// Money in integer minor units (cents). No floating point anywhere: amounts are
// `int` from parsing to storage; they become decimal text only when written to a
// file or shown. Ported from src-tauri/crates/core/src/money.rs and commission.rs.

const _zeroDecimal = {'JPY', 'HUF', 'TWD'};

/// 100% in basis points.
const maxBps = 10000;

int decimals(String currency) =>
    _zeroDecimal.contains(currency.toUpperCase()) ? 0 : 2;

/// `1,250.00` (Latin digits, `,` thousands, `.` decimals).
String formatNumber(int minor, String currency) {
  final dec = decimals(currency);
  final plain = formatPlain(minor, currency);
  final neg = plain.startsWith('-');
  final unsigned = neg ? plain.substring(1) : plain;
  final dot = unsigned.indexOf('.');
  final intPart = dot < 0 ? unsigned : unsigned.substring(0, dot);
  final grouped = intPart.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${neg ? '-' : ''}$grouped${dec > 0 ? unsigned.substring(dot) : ''}';
}

/// `1,250.00 USD`.
String formatAmount(int minor, String currency) =>
    '${formatNumber(minor, currency)} ${currency.toUpperCase()}';

/// Plain decimal without grouping, exact: `-1250.05`. Used for Excel `<v>` cells.
String formatPlain(int minor, String currency) {
  final dec = decimals(currency);
  final abs = minor.abs().toString().padLeft(dec + 1, '0');
  final sign = minor < 0 ? '-' : '';
  if (dec == 0) return '$sign$abs';
  return '$sign${abs.substring(0, abs.length - dec)}.${abs.substring(abs.length - dec)}';
}

/// `300` → `3.00%`.
String formatBps(int bps) =>
    '${bps ~/ 100}.${(bps % 100).abs().toString().padLeft(2, '0')}%';

/// `a × b / d` rounded half away from zero, in integers.
int mulDivHalfUp(int a, int b, int d) {
  final p = a * b;
  final q = (p.abs() * 2 + d) ~/ (2 * d);
  return p < 0 ? -q : q;
}

/// Commission on an amount: `round_half_up(amount × bps / 10000)`.
///
/// The owner's workbook does not round per row (F = E × M1); its totals are
/// `round(Σ E × rate)`. To match it, call this once on the summed amount, not per row.
int percentOf(int amountMinor, int bps) =>
    mulDivHalfUp(amountMinor, bps, maxBps);

const _symbols = {
  r'$': 'USD',
  '€': 'EUR',
  '£': 'GBP',
  '¥': 'JPY',
  '₺': 'TRY',
  '₪': 'ILS',
};

/// ISO code of the first currency symbol in [text] (`$` → USD).
String? currencyFromSymbol(String text) {
  for (final ch in text.split('')) {
    final c = _symbols[ch];
    if (c != null) return c;
  }
  return null;
}

/// Besides digits, an amount may carry spaces (also NBSP and narrow NBSP), quotes, plus and letters.
final _amountNoise = RegExp(r"^[\s  '+A-Za-z]$");

/// Parse a human-written amount into minor units of [currency] (ported from
/// money.rs::parse_amount). Accepts `1,234.56`, `1.234,56`, `€50,00`, `$1,234.56 USD`,
/// a leading `-`/`−`, and Arabic-Indic digits. When both `,` and `.` appear, the last
/// is the decimal separator; a single separator followed by exactly 3 digits groups
/// thousands. Returns null for anything ambiguous or invalid.
int? parseAmount(String text, String currency) {
  final dec = decimals(currency);
  var negative = false;
  final s = StringBuffer();
  for (final r in text.trim().runes) {
    final ch = String.fromCharCode(r);
    if ((r >= 0x30 && r <= 0x39) || ch == ',' || ch == '.') {
      s.write(ch);
    } else if (r >= 0x0660 && r <= 0x0669) {
      s.write(r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      s.write(r - 0x06F0);
    } else if (ch == '٫') {
      s.write('.');
    } else if (ch == '٬') {
      s.write(',');
    } else if (ch == '-' || ch == '−' || ch == '–') {
      if (s.isNotEmpty || negative) return null;
      negative = true;
    } else if (_amountNoise.hasMatch(ch) || _symbols.containsKey(ch)) {
      // Spaces, currency codes and symbols are ignored; the caller decides the currency.
    } else {
      return null;
    }
  }
  final str = s.toString();
  if (!RegExp(r'\d').hasMatch(str)) return null;
  final lastComma = str.lastIndexOf(',');
  final lastDot = str.lastIndexOf('.');
  String? decSep;
  if (lastComma >= 0 && lastDot >= 0) {
    decSep = lastComma > lastDot ? ',' : '.';
  } else if (lastComma >= 0 || lastDot >= 0) {
    final sep = lastComma >= 0 ? ',' : '.';
    final count = sep.allMatches(str).length;
    final after = str.length - str.lastIndexOf(sep) - 1;
    if (count == 1 && after != 3) decSep = sep;
  }
  var intPart = str;
  var fracPart = '';
  if (decSep != null) {
    final idx = str.lastIndexOf(decSep);
    intPart = str.substring(0, idx);
    fracPart = str.substring(idx + 1);
  }
  final groupSep = switch (decSep) {
    ',' => '.',
    '.' => ',',
    _ => intPart.contains(',') ? ',' : '.',
  };
  if (intPart.contains(groupSep == ',' ? '.' : ',')) return null;
  final groups = intPart.split(groupSep);
  if (groups.length > 1 &&
      (groups[0].isEmpty ||
          groups[0].length > 3 ||
          groups[0] == '0' ||
          groups.skip(1).any((g) => g.length != 3))) {
    return null;
  }
  final intDigits = groups.join();
  if (intDigits.isEmpty && fracPart.isEmpty) return null;
  final digits = RegExp(r'^\d*$');
  if (!digits.hasMatch(intDigits) || !digits.hasMatch(fracPart)) return null;
  var frac = fracPart;
  if (frac.length > dec) {
    // Extra fractional digits are allowed only if they are zeros ("100.00 JPY").
    if (frac.substring(dec).contains(RegExp('[^0]'))) return null;
    frac = frac.substring(0, dec);
  }
  frac = frac.padRight(dec, '0');
  // Keeps int arithmetic far from overflow (Rust uses checked_mul).
  if (intDigits.length > 15) return null;
  final v =
      (intDigits.isEmpty ? 0 : int.parse(intDigits)) * _pow10(dec) +
      (frac.isEmpty ? 0 : int.parse(frac));
  return negative ? -v : v;
}

int _pow10(int n) => n == 0 ? 1 : 10 * _pow10(n - 1);
