// Shared extraction helpers (ported from paypal/parser.rs).
import 'amount.dart';
import 'paypal.dart';

String lower(String s) => s.toLowerCase().replaceAll(RegExp('[’‘]'), "'");

final _alnum = RegExp(r'^[\p{L}\p{N}]', unicode: true);
bool startsAlnum(String s) => _alnum.hasMatch(s);

/// Value of the first line that starts with one of [labels] (case-insensitive): the rest
/// of the line after the label and an optional `:`; when empty, the next non-empty line.
String? labeled(ParsedEmail email, List<String> labels) {
  final lines = email.lines;
  for (final label in labels) {
    final labelL = lower(label);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!lower(line).startsWith(labelL)) continue;
      var rest = label.length <= line.length
          ? line.substring(label.length)
          : '';
      // "Amount received" must not match the label "Amount" as a word prefix.
      if (startsAlnum(rest)) continue;
      rest = rest.replaceFirst(RegExp('^[:  \\-–]+'), '').trim();
      if (rest.isNotEmpty) return rest;
      for (final next in lines.skip(i + 1)) {
        if (next.trim().isNotEmpty) return next.trim();
      }
      return null;
    }
  }
  return null;
}

FoundMoney? labeledMoney(ParsedEmail email, List<String> labels) {
  final v = labeled(email, labels);
  return v == null ? null : findFirst(v);
}

final _txnIdRe = RegExp(r'\b([0-9A-Z]{12,20})\b');
final _digit = RegExp(r'[0-9]');

/// A PayPal transaction id (12–20 upper-case letters/digits, at least one digit).
String? txnIdIn(String value) {
  for (final m in _txnIdRe.allMatches(value)) {
    if (_digit.hasMatch(m[1]!)) return m[1];
  }
  return null;
}

final _emailRe = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');

/// The first email address that is not PayPal's own.
String? emailIn(String value) {
  for (final m in _emailRe.allMatches(value)) {
    final e = m[0]!;
    if (!e.toLowerCase().split('@').last.contains('paypal')) return e;
  }
  return null;
}

const _months = [
  'jan',
  'feb',
  'mar',
  'apr',
  'may',
  'jun',
  'jul',
  'aug',
  'sep',
  'oct',
  'nov',
  'dec', //
];
const _zones = {
  'PST': -8, 'PDT': -7, 'MST': -7, 'MDT': -6, 'CST': -6, 'CDT': -5, //
  'EST': -5, 'EDT': -4, 'GMT': 0, 'UTC': 0, 'CET': 1, 'CEST': 2,
};

int? _month(String s) {
  final l = s.toLowerCase();
  if (l.length < 3) return null;
  final i = _months.indexOf(l.substring(0, 3));
  // Full names must be spelled right ("November"), as chrono's %B requires.
  const full = [
    'january', 'february', 'march', 'april', 'may', 'june', 'july', 'august', //
    'september', 'october', 'november', 'december',
  ];
  if (i < 0 || (l.length > 3 && full[i] != l)) return null;
  return i + 1;
}

DateTime? _date(int? y, int? m, int? d) {
  if (y == null || m == null || d == null || m < 1 || m > 12 || d < 1) {
    return null;
  }
  final dt = DateTime.utc(y, m, d);
  return dt.month == m && dt.day == d ? dt : null;
}

DateTime? _parseDay(String s, bool dayFirst) {
  final p = s.split(' ');
  if (p.length == 3) {
    final y = int.tryParse(p[2]);
    return _date(y, _month(p[0]), int.tryParse(p[1])) ??
        _date(y, _month(p[1]), int.tryParse(p[0]));
  }
  if (p.length != 1) return null;
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(s);
  if (iso != null) {
    return _date(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
  }
  final n = RegExp(r'^(\d{1,2})([/.\-])(\d{1,2})\2(\d{4})$').firstMatch(s);
  if (n == null) return null;
  final a = int.parse(n[1]!), b = int.parse(n[3]!), y = int.parse(n[4]!);
  // dd.mm.yyyy is always day-first; mm/dd/yyyy unless the language writes day first.
  if (dayFirst || n[2] == '.') return _date(y, b, a);
  return n[2] == '/' ? _date(y, a, b) : null;
}

/// Dates as PayPal writes them: `Nov 20, 2026`, `November 20, 2026 10:15:30 PST`,
/// `20 Nov 2026`, `2026-11-20`; [dayFirst]: numeric dates are `dd/mm/yyyy`.
DateTime? parsePaypalDate(
  String value,
  DateTime receivedAt, {
  bool dayFirst = false,
}) {
  final parts = collapse(value.replaceAll(',', '')).split(' ');
  var offsetH = 0;
  final tz = _zones[parts.last.toUpperCase()];
  if (tz != null) {
    offsetH = tz;
    parts.removeLast();
  }
  final t = parts.isEmpty
      ? null
      : RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(parts.last);
  if (t != null) parts.removeLast();
  final date = _parseDay(parts.join(' '), dayFirst);
  if (date == null) return null;
  if (t != null) {
    final h = int.parse(t[1]!),
        m = int.parse(t[2]!),
        s = int.parse(t[3] ?? '0');
    if (h > 23 || m > 59 || s > 59) return null;
    return DateTime.utc(date.year, date.month, date.day, h - offsetH, m, s);
  }
  // Date only: keep the reception time when it is the same calendar day, give or take one
  // day (the date is in the account's zone, e.g. Israel; the reception is in UTC).
  final r = receivedAt.toUtc();
  final days = DateTime.utc(
    r.year,
    r.month,
    r.day,
  ).difference(date).inDays.abs();
  return days <= 1 ? r : DateTime.utc(date.year, date.month, date.day, 12);
}
