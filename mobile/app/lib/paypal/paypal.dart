// PayPal email parsing (ported from paypal/mod.rs). An email is reduced to a
// [ParsedEmail] (subject + text lines); parsers.dart classifies it (type × language)
// and extracts the transaction.
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

export 'parsers.dart' show parseEmail;

final _bidi = RegExp('[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069\uFEFF]');
final _ws = RegExp(r'\s+');

/// Removes the bidi control marks PayPal puts around numbers in RTL emails.
String stripBidi(String s) => s.replaceAll(_bidi, '');

String collapse(String s) =>
    s.trim().split(_ws).where((w) => w.isNotEmpty).join(' ');

class ParsedEmail {
  ParsedEmail._(this.subject, this.fromAddr, this.receivedAt, this.lines);

  /// Built from the stored fields; HTML is preferred over the plain-text part.
  factory ParsedEmail(
    String subject,
    String fromAddr,
    DateTime receivedAt, {
    String? bodyHtml,
    String? bodyText,
  }) {
    List<String> clean(String t) =>
        stripBidi(t)
            .split('\n')
            .map(collapse)
            .where((l) => l.isNotEmpty)
            .toList();
    final html = bodyHtml?.trim().isNotEmpty == true ? bodyHtml : null;
    var lines = clean(html != null ? htmlToText(html) : bodyText ?? '');
    if (lines.isEmpty && bodyText != null) lines = clean(bodyText);
    return ParsedEmail._(
      collapse(stripBidi(subject)),
      fromAddr,
      receivedAt.toUtc(),
      lines,
    );
  }

  final String subject;
  final String fromAddr;
  final DateTime receivedAt;

  /// Non-empty, trimmed text lines of the body (bidi marks removed, spaces collapsed).
  final List<String> lines;

  String get text => lines.join('\n');
}

/// What a PayPal email says happened.
enum Event {
  normal,

  /// Not cleared yet (eCheck, or "… is pending"): stored as `pending`.
  pending,

  /// eCheck cleared: completes the transaction with the same id.
  cleared,

  /// Funds on hold: marks the existing transaction pending, never creates one.
  onHold,
}

/// Values of the `transactions.type` column.
enum TxnKind { received, sent, refund, reversal }

class ParsedTransaction {
  const ParsedTransaction({
    required this.kind,
    required this.paypalTxnId,
    this.relatedTxnId,
    required this.grossMinor,
    required this.currency,
    this.feeMinor,
    required this.occurredAt,
    this.payerName,
    this.payerEmail,
    this.payerNote,
    this.messageStatus,
    this.event = Event.normal,
    this.needsReview = false,
  });
  final TxnKind kind;
  final String paypalTxnId;
  final String? relatedTxnId;
  final int grossMinor;
  final String currency;
  final int? feeMinor;
  final DateTime occurredAt;

  /// The other party: the payer, or the payee of a `sent` payment.
  final String? payerName;
  final String? payerEmail;
  final String? payerNote;
  final String? messageStatus;
  final Event event;

  /// Set by the generic fallback parser: the owner should check the data.
  final bool needsReview;
}

sealed class Outcome {
  const Outcome();
}

class Parsed extends Outcome {
  const Parsed(this.parser, this.txn);
  final String parser;
  final ParsedTransaction txn;
}

class Ignored extends Outcome {
  const Ignored(this.reason);
  final String reason;
}

class Failed extends Outcome {
  const Failed(this.reason, [this.parser]);
  final String reason;
  final String? parser;
}

const _block = {
  'p',
  'div',
  'br',
  'tr',
  'td',
  'th',
  'li',
  'ul',
  'ol',
  'table',
  'tbody',
  'thead', //
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'section', 'center', 'hr', 'blockquote',
};
const _skip = {'script', 'style', 'head', 'title', 'noscript'};

class _Out {
  final buf = StringBuffer();
  String last = '';
  void write(String s) {
    buf.write(s);
    last = s[s.length - 1];
  }

  bool get atLineStart => buf.isEmpty || last == '\n';
}

void _walk(dom.Node node, _Out out) {
  if (node is dom.Text) {
    final t = collapse(node.data);
    if (t.isNotEmpty) {
      if (!out.atLineStart && out.last != ' ') out.write(' ');
      out.write(t);
    }
    return;
  }
  if (node is dom.Element) {
    final name = node.localName ?? '';
    if (_skip.contains(name)) return;
    final block = _block.contains(name);
    if (block && out.last != '\n') out.write('\n');
    for (final c in node.nodes) {
      _walk(c, out);
    }
    // Keep the address of mailto: links ("Dana White" → "Dana White (dana@example.com)").
    final href = name == 'a' ? node.attributes['href']?.trim() : null;
    if (href != null && href.startsWith('mailto:')) {
      final addr = href.substring(7).split('?').first.trim();
      if (addr.contains('@') && !out.buf.toString().contains(addr)) {
        out.write(' ($addr)');
      }
    }
    if (block && out.last != '\n') out.write('\n');
    return;
  }
  for (final c in node.nodes) {
    _walk(c, out);
  }
}

/// HTML → text with one line per block element.
String htmlToText(String source) {
  final out = _Out();
  _walk(html.parse(source), out);
  return out.buf.toString();
}
