// Classify a PayPal email by type × language from its subject, extract the fields with
// that language's labels (English as a fallback), and fall back to a generic parser
// whose result needs review. Ported from paypal/parsers/mod.rs, plus the mobile kinds
// (SPEC-MOBILE §7): "You sent a payment" → `sent`, "… is pending" → pending.
import 'amount.dart';
import 'lang.dart';
import 'parser.dart';
import 'paypal.dart';

enum Kind { payment, echeckPending, echeckCleared, onHold, refund, reversal }

bool _has(String textLower, List<String> phrases) =>
    phrases.any((p) => textLower.contains(lower(p)));

final _cache = <String, RegExp>{};
RegExp _re(String p) => _cache[p] ??= RegExp(p, caseSensitive: false);

/// Type and language of a financial PayPal email, from its subject.
(Kind, Lang)? classify(ParsedEmail email) {
  final s = lower(email.subject);
  for (final lang in allLangs) {
    if (_has(s, lang.refundSubjects)) return (Kind.refund, lang);
    if (_has(s, lang.reversalSubjects)) return (Kind.reversal, lang);
    if (_has(s, lang.echeckWords)) {
      if (_has(s, lang.clearedWords)) return (Kind.echeckCleared, lang);
      if (_has(s, lang.pendingWords)) return (Kind.echeckPending, lang);
    }
    if (_has(s, lang.onHoldSubjects)) return (Kind.onHold, lang);
    if (_has(s, lang.paymentSubjects)) return (Kind.payment, lang);
  }
  return null;
}

/// Labels of [lang] followed by the English ones.
List<String> _labels(Lang lang, List<String> Function(Lang) pick) => [
  ...pick(lang),
  if (lang.code != en.code) ...pick(en),
];

final _id17 = RegExp(r'\b([0-9A-Z]{17})\b');
final _letter = RegExp('[A-Z]');
final _digitRe = RegExp('[0-9]');

/// PayPal transaction ids: 17 upper-case letters/digits with a digit and a letter.
List<String> _ids17(String text) {
  final out = <String>[];
  for (final m in _id17.allMatches(text)) {
    final id = m[1]!;
    if (_digitRe.hasMatch(id) && _letter.hasMatch(id) && !out.contains(id)) {
      out.add(id);
    }
  }
  return out;
}

String? _labeledId(ParsedEmail e, List<String> labels) {
  final v = labeled(e, labels);
  return v == null ? null : txnIdIn(v);
}

/// "{name} sent you {amount}" (and the other languages' forms) → (name, amount text).
(String, String?)? _sentYou(ParsedEmail email, Lang lang) {
  final patterns = _labels(lang, (l) => l.sentYou);
  for (final line in [...email.lines, email.subject]) {
    for (final p in patterns) {
      final m = _re(p).firstMatch(line);
      if (m != null) {
        final hasAmount = m.groupNames.contains('amount');
        return (
          m.namedGroup('name') ?? '',
          hasAmount ? m.namedGroup('amount') : null,
        );
      }
    }
  }
  return null;
}

/// Strip an email address in parentheses or angle brackets from a name.
String? _cleanName(String s) {
  var n = s;
  for (final (open, close) in [('(', ')'), ('<', '>')]) {
    final a = n.indexOf(open), b = n.lastIndexOf(close);
    if (a >= 0 && a < b && n.substring(a, b).contains('@')) {
      n = n.substring(0, a) + n.substring(b + 1);
    }
  }
  n = n.trim().replaceFirst(RegExp(r'[.,:!،]+$'), '').trim();
  return n.isEmpty || n.contains('@') || n.runes.length > 120 ? null : n;
}

String _trimQuotes(String s) =>
    s.trim().replaceAll(RegExp('^["“”„«»]+|["“”„«»]+\$'), '').trim();

/// "Note from John Doe: text", "Note from John Doe:" + next line, or "Message: text".
String? _note(ParsedEmail email, Lang lang) {
  final noteLabels = _labels(lang, (l) => l.note);
  for (var i = 0; i < email.lines.length; i++) {
    final line = email.lines[i];
    final l = lower(line);
    final label = noteLabels.where((n) => l.startsWith(lower(n))).firstOrNull;
    if (label == null) continue;
    final rest = line.substring(label.length);
    final labelL = label.toLowerCase();
    if (startsAlnum(rest) && !label.endsWith(' ')) {
      // "Messages" for label "Message"; but "הודעה מ" + name is fine.
      if (!['from', 'מ', 'من'].any(labelL.endsWith)) continue;
    }
    final colon = rest.indexOf(':');
    var value = colon >= 0
        ? _trimQuotes(rest.substring(colon + 1))
        : ['from', ' מ', 'من'].any(labelL.endsWith)
        ? ''
        : _trimQuotes(rest);
    if (value.isEmpty && i + 1 < email.lines.length) {
      value = _trimQuotes(email.lines[i + 1]);
    }
    if (value.isNotEmpty) return value;
  }
  return null;
}

DateTime _occurredAt(ParsedEmail email, Lang lang) {
  final d = labeled(email, _labels(lang, (l) => l.date));
  return (d == null
          ? null
          : parsePaypalDate(
              d,
              email.receivedAt,
              dayFirst: lang.code != 'en',
            )) ??
      email.receivedAt;
}

String? _status(ParsedEmail email, Lang lang) =>
    labeled(email, _labels(lang, (l) => l.status));

FoundMoney? _firstMoney(ParsedEmail email) =>
    findFirst(email.subject) ?? email.lines.map(findFirst).nonNulls.firstOrNull;

class _Missing implements Exception {
  const _Missing(this.field);
  final String field;
}

String _txnId(ParsedEmail email, Lang lang) {
  final labels = _labels(lang, (l) => l.txnId);
  final line = email.lines
      .where((l) => labels.any((t) => lower(l).contains(lower(t))))
      .firstOrNull;
  return _labeledId(email, labels) ??
      (line == null ? null : txnIdIn(line)) ??
      _ids17(email.text).firstOrNull ??
      (throw const _Missing('paypal_txn_id'));
}

/// Payments, pending/cleared and on-hold notices share the same fields.
ParsedTransaction _parsePayment(ParsedEmail email, Lang lang, Event event) {
  final id = _txnId(email, lang);
  final sent = _sentYou(email, lang);
  final sentAmount = sent?.$2;
  final gross =
      labeledMoney(email, _labels(lang, (l) => l.gross)) ??
      (sentAmount == null ? null : findFirst(sentAmount)) ??
      _firstMoney(email) ??
      (throw const _Missing('gross'));
  bool sameCur(FoundMoney m) =>
      m.currency == gross.currency && m.minor <= gross.minor;
  final fee = labeledMoney(email, _labels(lang, (l) => l.fee));
  final net = labeledMoney(email, _labels(lang, (l) => l.net));
  final feeMinor = fee != null && sameCur(fee)
      ? fee.minor
      : net != null && sameCur(net)
      ? gross.minor - net.minor
      : null;
  final payerName =
      (sent == null ? null : _cleanName(sent.$1)) ??
      _nameFrom(labeled(email, _labels(lang, (l) => l.payerName))) ??
      _labels(lang, (l) => l.subjectFrom)
          .map((p) => _re(p).firstMatch(email.subject)?.namedGroup('name'))
          .map(_nameFrom)
          .nonNulls
          .firstOrNull;
  final payerEmail =
      _emailFrom(labeled(email, _labels(lang, (l) => l.payerEmail))) ??
      (payerName == null
          ? null
          : email.lines
                .where((l) => l.contains(payerName))
                .map(emailIn)
                .nonNulls
                .firstOrNull);
  return ParsedTransaction(
    kind: TxnKind.received,
    paypalTxnId: id,
    grossMinor: gross.minor,
    currency: gross.currency,
    feeMinor: feeMinor,
    occurredAt: _occurredAt(email, lang),
    payerName: payerName,
    payerEmail: payerEmail,
    payerNote: _note(email, lang),
    messageStatus: _status(email, lang),
    event: event,
  );
}

String? _nameFrom(String? v) => v == null ? null : _cleanName(v);
String? _emailFrom(String? v) => v == null ? null : emailIn(v);

/// Money the owner sent (mobile only): the payee is in "… to {name}".
ParsedTransaction _parseSent(ParsedEmail email, Lang lang, Event event) {
  final id = _txnId(email, lang);
  final gross =
      labeledMoney(email, _labels(lang, (l) => l.gross)) ??
      _firstMoney(email) ??
      (throw const _Missing('gross'));
  final payee = _labels(lang, (l) => l.sentTo)
      .expand(
        (p) => [email.subject, ...email.lines].map((t) => _re(p).firstMatch(t)),
      )
      .map((m) => _nameFrom(m?.namedGroup('name')))
      .nonNulls
      .firstOrNull;
  return ParsedTransaction(
    kind: TxnKind.sent,
    paypalTxnId: id,
    grossMinor: gross.minor,
    currency: gross.currency,
    occurredAt: _occurredAt(email, lang),
    payerName: payee,
    payerNote: _note(email, lang),
    messageStatus: _status(email, lang),
    event: event,
  );
}

ParsedTransaction _parseRefund(ParsedEmail email, Lang lang) {
  final related = _labeledId(email, _labels(lang, (l) => l.originalId));
  var own = _labeledId(email, _labels(lang, (l) => l.refundId));
  if (own != null && own == related) own = null;
  own ??= _ids17(email.text).where((id) => id != related).firstOrNull;
  final id =
      own ??
      (related != null
          ? 'REFUND-$related'
          : throw const _Missing('paypal_txn_id'));
  final gross =
      labeledMoney(email, _labels(lang, (l) => l.refundAmount)) ??
      _firstMoney(email) ??
      (throw const _Missing('gross'));
  return ParsedTransaction(
    kind: TxnKind.refund,
    paypalTxnId: id,
    relatedTxnId: related,
    grossMinor: gross.minor,
    currency: gross.currency,
    occurredAt: _occurredAt(email, lang),
    payerName:
        _nameFrom(labeled(email, _labels(lang, (l) => l.refundTo))) ??
        _nameFrom(
          _re(r'refund(?:\s+of\s+.+?)?\s+to\s+(?<name>[^\d$€£¥₺₪].*?)\s*$')
              .firstMatch(email.subject)
              ?.namedGroup('name'),
        ),
    payerEmail: _emailFrom(labeled(email, _labels(lang, (l) => l.payerEmail))),
    messageStatus: _status(email, lang),
  );
}

ParsedTransaction _parseReversal(ParsedEmail email, Lang lang) {
  var original =
      _labeledId(email, _labels(lang, (l) => l.originalId)) ??
      _labeledId(email, _labels(lang, (l) => l.txnId));
  final reversalId = _labeledId(email, _labels(lang, (l) => l.reversalId));
  final caseValue = labeled(
    email,
    _labels(lang, (l) => l.caseId),
  )?.split(_spaces).first;
  final caseId = caseValue != null && _digitRe.hasMatch(caseValue)
      ? caseValue
      : null;
  original ??= _ids17(email.text).firstOrNull;
  final id = reversalId != null && reversalId != original
      ? reversalId
      : caseId != null
      ? 'REV-$caseId'
      : original != null
      ? 'REV-$original'
      : throw const _Missing('paypal_txn_id');
  final gross =
      labeledMoney(email, _labels(lang, (l) => l.reversalAmount)) ??
      _firstMoney(email) ??
      (throw const _Missing('gross'));
  final buyer = labeled(email, _labels(lang, (l) => l.buyer));
  return ParsedTransaction(
    kind: TxnKind.reversal,
    paypalTxnId: id,
    relatedTxnId: original,
    grossMinor: gross.minor,
    currency: gross.currency,
    occurredAt: _occurredAt(email, lang),
    payerName: buyer != null && !buyer.contains('@') ? buyer : null,
    payerNote: labeled(email, _labels(lang, (l) => l.reason)),
    messageStatus: _status(email, lang),
  );
}

final _spaces = RegExp(r'\s+');

/// Last resort for a verified PayPal email no specialised parser understood: a 17-char
/// PayPal id and an amount with a currency make a transaction that needs review.
ParsedTransaction _parseGeneric(ParsedEmail email, Event event) {
  final text = email.text;
  final ids = _ids17('${email.subject}\n$text');
  final id = ids.firstOrNull ?? (throw const _Missing('paypal_txn_id'));
  final money =
      [...findAll(email.subject), ...findAll(text)].firstOrNull ??
      (throw const _Missing('gross'));
  final s = lower('${email.subject}\n$text');
  final kind = allLangs.any((l) => _has(s, l.refundSubjects))
      ? TxnKind.refund
      : allLangs.any((l) => _has(s, l.reversalSubjects))
      ? TxnKind.reversal
      : TxnKind.received;
  final payer = _nameFrom(
    allLangs.map((l) => _sentYou(email, l)).nonNulls.firstOrNull?.$1,
  );
  return ParsedTransaction(
    kind: kind,
    paypalTxnId: id,
    relatedTxnId: kind == TxnKind.received || ids.length < 2 ? null : ids[1],
    grossMinor: money.minor,
    currency: money.currency,
    occurredAt: email.receivedAt,
    payerName: payer,
    payerEmail: payer == null
        ? null
        : email.lines
              .where((l) => l.contains(payer))
              .map(emailIn)
              .nonNulls
              .firstOrNull,
    messageStatus: labeled(email, [for (final l in allLangs) ...l.status]),
    event: event,
    needsReview: true,
  );
}

Outcome parseEmail(ParsedEmail email) {
  final subject = lower(email.subject);
  // Mobile: "… is pending" in any language makes a received or sent payment pending.
  final pending = allLangs.any((l) => _has(subject, l.pendingWords))
      ? Event.pending
      : Event.normal;
  final classified = classify(email);
  // Refunds and reversals are decided first ("geri ödeme gönderdiniz" contains
  // "ödeme gönderdiniz").
  final refundOrReversal =
      classified != null &&
      (classified.$1 == Kind.refund || classified.$1 == Kind.reversal);
  if (!refundOrReversal) {
    final sentLang = allLangs
        .where((l) => _has(subject, l.sentSubjects))
        .firstOrNull;
    if (sentLang != null) {
      return _run(
        'paypal_sent_${sentLang.code}',
        () => _parseSent(email, sentLang, pending),
      );
    }
    if (allLangs.any(
      (l) =>
          _has(subject, l.notIncomeSubjects) ||
          _has(subject, l.refundReceivedSubjects),
    )) {
      return const Ignored('not_transactional');
    }
  }
  if (classified != null) {
    final (kind, lang) = classified;
    return _run(
      'paypal_${_slug(kind)}_${lang.code}',
      () => switch (kind) {
        Kind.payment => _parsePayment(email, lang, pending),
        Kind.echeckPending => _parsePayment(email, lang, Event.pending),
        Kind.echeckCleared => _parsePayment(email, lang, Event.cleared),
        Kind.onHold => _parsePayment(email, lang, Event.onHold),
        Kind.refund => _parseRefund(email, lang),
        Kind.reversal => _parseReversal(email, lang),
      },
    );
  }
  if (allLangs.any((l) => _has(subject, l.nonTransactional))) {
    return const Ignored('not_transactional');
  }
  try {
    return Parsed('paypal_generic', _parseGeneric(email, pending));
  } on _Missing catch (e) {
    return allLangs.any((l) => _has(subject, l.moneyCues))
        ? Failed('missing_field:${e.field}')
        : const Ignored('not_transactional');
  }
}

Outcome _run(String parser, ParsedTransaction Function() parse) {
  try {
    return Parsed(parser, parse());
  } on _Missing catch (e) {
    return Failed('missing_field:${e.field}', parser);
  }
}

String _slug(Kind k) => switch (k) {
  Kind.payment => 'payment',
  Kind.echeckPending => 'echeck_pending',
  Kind.echeckCleared => 'echeck_cleared',
  Kind.onHold => 'on_hold',
  Kind.refund => 'refund',
  Kind.reversal => 'reversal',
};
