// Dates are stored as UTC ISO-8601 text and shown in phone time as
// `YYYY-MM-DD HH:mm` with Latin digits (SPEC §2).

import 'package:clock/clock.dart';

String _pad2(int n) => n.toString().padLeft(2, '0');

/// `2026-12-05 14:03` in local time.
String formatDateTime(String isoUtc) {
  final d = DateTime.parse(isoUtc).toLocal();
  return '${formatDate(d)} ${_pad2(d.hour)}:${_pad2(d.minute)}';
}

/// `2026-12-05`.
String formatDate(DateTime d) => '${d.year}-${_pad2(d.month)}-${_pad2(d.day)}';

String nowIso() => clock.now().toUtc().toIso8601String();
