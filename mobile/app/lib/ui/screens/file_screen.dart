import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../l10n/strings_ar.dart';
import '../../app/input.dart';
import '../../data/database.dart';
import '../../ledger/ledger.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/money.dart';
import '../widgets/stats.dart';

enum Period { daily, weekly, monthly }

/// Transfers added per day (last 7), week (last 6) or month (last 6), oldest first.
List<Bar> bucketize(List<WrittenItem> items, Period p, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final starts = switch (p) {
    Period.daily => [
      for (var i = 6; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ],
    Period.weekly => [
      for (var i = 5; i >= 0; i--)
        DateTime(today.year, today.month, today.day - 6 - 7 * i),
    ],
    Period.monthly => [
      for (var i = 5; i >= 0; i--) DateTime(today.year, today.month - i),
    ],
  };
  final end = switch (p) {
    Period.monthly => DateTime(today.year, today.month + 1),
    _ => DateTime(today.year, today.month, today.day + 1),
  };
  return [
    for (var i = 0; i < starts.length; i++)
      Bar(
        p == Period.monthly
            ? '${starts[i].month}/${starts[i].year % 100}'
            : '${starts[i].day}/${starts[i].month}',
        items
            .where(
              (it) =>
                  it.kind == 'txn' &&
                  !it.sentAt.isBefore(starts[i]) &&
                  it.sentAt.isBefore(
                    i + 1 < starts.length ? starts[i + 1] : end,
                  ),
            )
            .fold(0, (s, it) => s + it.amountUsd),
      ),
  ];
}

class FileScreen extends ConsumerStatefulWidget {
  const FileScreen(this.id, {super.key});
  final int id;
  @override
  ConsumerState<FileScreen> createState() => _FileScreenState();
}

class _FileScreenState extends ConsumerState<FileScreen> {
  var _period = Period.daily;
  var _sheet = 0;

  /// The rate is typed as a percentage; two decimals of a percent are whole bps.
  Future<void> _editRate(
    BuildContext context,
    LedgerFile file,
    SheetInfo sheet,
  ) async {
    final ctl = TextEditingController(
      text: formatPlain(sheet.commissionBps, 'USD'),
    );
    final bps = await showDialog<int>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: Text('${S.editRate} — ${S.sheetName(sheet.currency)}'),
            content: TextField(
              controller: ctl,
              autofocus: true,
              textDirection: TextDirection.ltr,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: S.rate,
                suffixText: '%',
                errorText: error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(S.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final v = parseMinor(ctl.text, 'USD');
                  if (v != null && v >= 0 && v <= maxBps) {
                    Navigator.pop(ctx, v);
                  } else {
                    setState(() => error = S.rateInvalid);
                  }
                },
                child: const Text(S.save),
              ),
            ],
          ),
        );
      },
    );
    ctl.dispose();
    if (bps == null || bps == sheet.commissionBps) return;
    try {
      await ref.read(actionsProvider).setRate(file, sheet.name, bps);
    } on LedgerException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = ref
        .watch(filesProvider)
        .value
        ?.where((f) => f.id == widget.id)
        .firstOrNull;
    if (file == null) return const AppPage(title: S.files, body: SizedBox());
    final info = ref.watch(fileInfoProvider(file.uri)).value;
    final items = ref.watch(fileItemsProvider(file.id)).value ?? const [];
    final access = ref.read(fileAccessProvider);
    final sheets = info?.sheets ?? const [];
    final sheet = sheets.isEmpty
        ? null
        : sheets[_sheet.clamp(0, sheets.length - 1)];
    return AppPage(
      title: file.title,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Text(
            file.displayPath,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (sheets.any((s) => s.freeRows <= nearlyFullRows)) ...[
            const SizedBox(height: 8),
            Text(
              S.ledgerNearlyFull,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.warning),
            ),
          ],
          const SizedBox(height: 12),
          SegmentedPills(
            values: Period.values,
            labels: const [S.daily, S.weekly, S.monthly],
            selected: _period,
            onChanged: (p) => setState(() => _period = p),
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.addedTransfers,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                BarStats(
                  bucketize(items, _period, clock.now()),
                  key: ValueKey(_period),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => context.push('/payment?file=${file.id}'),
                icon: const Icon(LucideIcons.wallet),
                label: const Text(S.recordPayment),
              ),
              OutlinedButton.icon(
                onPressed: () => access.share(Uri.parse(file.uri)),
                icon: const Icon(LucideIcons.share2),
                label: const Text(S.share),
              ),
              OutlinedButton.icon(
                onPressed: () => access.open(Uri.parse(file.uri)),
                icon: const Icon(LucideIcons.externalLink),
                label: const Text(S.open),
              ),
              OutlinedButton.icon(
                onPressed: file.isDefault
                    ? null
                    : () => ref.read(actionsProvider).setDefault(file.id),
                icon: const Icon(LucideIcons.star),
                label: Text(file.isDefault ? S.isDefault : S.setDefault),
              ),
              OutlinedButton.icon(
                onPressed: sheet == null
                    ? null
                    : () => _editRate(context, file, sheet),
                icon: const Icon(LucideIcons.percent),
                label: Text(
                  sheet == null
                      ? S.editRate
                      : '${S.editRate} (${formatBps(sheet.commissionBps)})',
                ),
              ),
            ],
          ),
          SectionHeader(S.summary),
          if (sheets.length > 1) ...[
            SegmentedPills(
              values: [for (var i = 0; i < sheets.length; i++) i],
              labels: [for (final s in sheets) S.sheetName(s.currency)],
              selected: _sheet,
              onChanged: (i) => setState(() => _sheet = i),
            ),
            const SizedBox(height: 10),
          ],
          if (sheet != null) SummaryGrid(sheet.summary),
          SectionHeader(S.latestRows),
          if (items.isEmpty)
            const EmptyState(icon: LucideIcons.rows3, title: S.noRows),
          for (final it in items.take(10))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radius: AppRadius.tile,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        '#${it.seq}',
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.kind == 'payment' ? S.recordPayment : it.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${it.sheet} · ${formatDate(it.sentAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AmountText(
                      it.kind == 'payment' ? -it.amountUsd : it.amountUsd,
                      'USD',
                      signed: true,
                      color: it.kind == 'payment' ? AppColors.negative : null,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
