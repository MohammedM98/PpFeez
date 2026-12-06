// Contract for pulling PayPal emails from Gmail (SPEC §3, §7). Session 3 implements it.

sealed class PullRange {
  const PullRange();
}

/// Since the last pull (the default).
class PullNew extends PullRange {
  const PullNew();
}

class PullLastDays extends PullRange {
  const PullLastDays(this.days);
  final int days;
}

class PullBetween extends PullRange {
  const PullBetween(this.from, this.to);
  final DateTime from, to;
}

class PullAll extends PullRange {
  const PullAll();
}

class PullProgress {
  const PullProgress({
    required this.fetched,
    required this.total,
    this.newTransactions = 0,
    this.ignored = 0,
    this.failed = 0,
    this.done = false,
  });
  final int fetched, total, newTransactions, ignored, failed;
  final bool done;
}

class MailException implements Exception {
  const MailException(this.code, this.message);
  /// offline | auth_failed | imap_disabled | connection | cancelled
  /// | invalid_range (PullRange rejected) | validation (MailboxService input)
  final String code;
  /// Arabic, ready to show.
  final String message;
  @override
  String toString() => 'MailException($code): $message';
}

abstract interface class MailPuller {
  /// Fetches, verifies (sender domain + DKIM) and parses; stores results in the database.
  /// Cancelling the subscription stops safely; what was stored stays.
  Stream<PullProgress> pull(int mailboxId, PullRange range);
}
