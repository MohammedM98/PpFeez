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
