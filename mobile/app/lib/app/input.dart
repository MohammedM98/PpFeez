import '../core/money.dart';

/// Parses what the owner typed (`1,250.5`, `٢٥`, `-3`) into minor units, without
/// floating point. Null when it is not a plain amount for [currency].
int? parseMinor(String text, String currency) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var s = text
      .trim()
      .replaceAll(',', '')
      .replaceAll('٬', '')
      .replaceAll('٫', '.');
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(arabic[i], '$i');
  }
  final m = RegExp(r'^(-?)(\d+)(?:\.(\d*))?$').firstMatch(s);
  if (m == null) return null;
  final dec = decimals(currency);
  final frac = m[3] ?? '';
  if (frac.length > dec) return null;
  final f = frac.padRight(dec, '0');
  final v = int.parse(m[2]!) * _pow10(dec) + (f.isEmpty ? 0 : int.parse(f));
  return m[1] == '-' ? -v : v;
}

int _pow10(int n) => n == 0 ? 1 : 10 * _pow10(n - 1);
