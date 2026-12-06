// The "Pull" button (ported from mail/pull.rs): incremental UID-based sync in batches of
// 50, progress after each batch, safe cancellation between batches, and safe resumption
// after a failure (what was stored stays; last_uid only moves forward).
import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/database.dart';
import '../l10n/strings_ar.dart';
import '../paypal/domains.dart';
import 'imap_source.dart';
import 'ingest.dart';
import 'mail.dart';

const batchSize = 50;
const maxRangeDays = 3650;

/// Secure-storage key of a mailbox's app password (SPEC §4).
String mailboxKey(int id) => 'ppfeez:mailbox:$id';

/// Settings key: extra PayPal sender domains the owner trusts, comma-separated.
const extraDomainsKey = 'extra_paypal_domains';

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// The local calendar days a range covers (inclusive); null = no date window.
(DateTime, DateTime)? resolveRange(PullRange range, DateTime nowLocal) {
  final today = _day(nowLocal);
  switch (range) {
    case PullNew() || PullAll():
      return null;
    case PullLastDays(:final days):
      if (days < 1 || days > maxRangeDays) {
        throw const MailException('invalid_range', S.rangeDays);
      }
      return (today.subtract(Duration(days: days - 1)), today);
    case PullBetween(:final from, :final to):
      final f = _day(from), t = _day(to);
      if (f.isAfter(t)) {
        throw const MailException('invalid_range', S.rangeOrder);
      }
      if (t.isAfter(today)) {
        throw const MailException('invalid_range', S.rangeFuture);
      }
      return (f, t);
  }
}

class GmailPuller implements MailPuller {
  GmailPuller(
    this.db,
    this.secrets, {
    MailConnector? connect,
    DateTime Function()? now,
  }) : _connect = connect ?? ImapMailSource.connect,
       _now = now ?? DateTime.now;

  final AppDatabase db;
  final FlutterSecureStorage secrets;
  final MailConnector _connect;
  final DateTime Function() _now;

  @override
  Stream<PullProgress> pull(int mailboxId, PullRange range) async* {
    final window = resolveRange(range, _now());
    final mb = await (db.select(
      db.mailboxes,
    )..where((m) => m.id.equals(mailboxId))).getSingleOrNull();
    if (mb == null) throw const MailException('connection', S.mailNotFound);
    final password = await secrets.read(key: mailboxKey(mb.id));
    if (password == null) {
      throw const MailException('auth_failed', S.mailNoPassword);
    }
    final extra =
        (await (db.select(
              db.settings,
            )..where((s) => s.key.equals(extraDomainsKey))).getSingleOrNull())
            ?.value
            .split(',') ??
        const <String>[];
    final domains = DomainSet(extra);

    final source = await _connect(mb.imapHost, mb.port, mb.email, password);
    try {
      final validity = await source.examine(mb.folder);
      final changed = mb.uidValidity != validity;
      var lastUid = changed ? 0 : mb.lastUid ?? 0;
      if (changed) {
        // First pull, or the server renumbered the folder: old UIDs mean nothing any more.
        // Message-ID de-duplication keeps stored emails from repeating.
        await _updateMailbox(
          mb.id,
          MailboxesCompanion(
            uidValidity: Value(validity),
            lastUid: const Value(0),
          ),
        );
      }
      final query = paypalFromQuery(extra);
      final uids = switch ((range, window)) {
        (PullNew(), _) => await source.search(
          query,
          afterUid: changed ? null : lastUid,
        ),
        // IMAP dates are whole days in the server's zone: widen by a day on each side,
        // then keep each message by its Date header in local time.
        (_, (final from, final to)) => await source.search(
          query,
          since: from.subtract(const Duration(days: 1)),
          before: to.add(const Duration(days: 2)),
        ),
        _ => await source.search(query),
      };

      var total = uids.length, fetched = 0, added = 0, ignored = 0, failed = 0;
      PullProgress progress({bool done = false}) => PullProgress(
        fetched: fetched,
        total: total,
        newTransactions: added,
        ignored: ignored,
        failed: failed,
        done: done,
      );
      yield progress();

      for (var i = 0; i < uids.length; i += batchSize) {
        final batch = uids.sublist(i, (i + batchSize).clamp(0, uids.length));
        for (final m in await source.fetch(batch)) {
          final uid = m.uid ?? 0;
          final e = extract(m, 'ppfeez-no-id:${mb.id}:$validity:$uid', _now());
          if (window != null && e != null) {
            final day = _day(e.receivedAt.toLocal());
            if (day.isBefore(window.$1) || day.isAfter(window.$2)) {
              total--; // outside the chosen range: not stored, not counted
              continue;
            }
          }
          fetched++;
          final outcome = e == null
              ? Ingested.failed
              : await ingest(
                  db,
                  mailboxId: mb.id,
                  recipient: mb.email,
                  uid: uid,
                  email: e,
                  domains: domains,
                );
          switch (outcome) {
            case Ingested.added:
              added++;
            case Ingested.ignored:
              ignored++;
            case Ingested.failed:
              failed++;
            case Ingested.duplicate || Ingested.alreadySeen:
              break;
          }
        }
        final maxUid = batch.reduce((a, b) => a > b ? a : b);
        if (maxUid > lastUid) {
          lastUid = maxUid;
          // Compared in SQL too: a second pull running at the same time may have
          // saved a higher value already, and last_uid only moves forward.
          await (db.update(db.mailboxes)..where(
                (m) =>
                    m.id.equals(mb.id) &
                    (m.lastUid.isNull() |
                        m.lastUid.isSmallerThanValue(lastUid)),
              ))
              .write(MailboxesCompanion(lastUid: Value(lastUid)));
        }
        // Cancelling the subscription stops here, between batches.
        yield progress();
      }
      await _updateMailbox(
        mb.id,
        MailboxesCompanion(lastPullAt: Value(isoUtc(_now()))),
      );
      yield progress(done: true);
    } finally {
      await source.logout();
    }
  }

  Future<void> _updateMailbox(int id, MailboxesCompanion c) =>
      (db.update(db.mailboxes)..where((m) => m.id.equals(id))).write(c);
}
