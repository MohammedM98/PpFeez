import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/input.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/glass.dart';
import '../widgets/money.dart';
import 'send_sheet.dart';

class TxnScreen extends ConsumerWidget {
  const TxnScreen(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref
        .watch(txnViewsProvider)
        .value
        ?.where((v) => v.txn.id == id)
        .firstOrNull;
    if (v == null) return const AppPage(title: S.txnDetails, body: SizedBox());
    final t = v.txn;
    final customers = ref.watch(customersProvider).value ?? const [];
    return AppPage(
      title: S.txnDetails,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const IconCircle(
                  LucideIcons.arrowDownLeft,
                  size: 56,
                  color: AppColors.positive,
                ),
                const SizedBox(height: 12),
                Text(
                  t.senderName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  formatDateTime(t.receivedAt),
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                AmountText(
                  t.grossMinor,
                  t.currency,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                StatusBadge.forTxn(v),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _NetCard(v, key: ValueKey('net${t.id}${t.netUsdMinor}')),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: t.customerId,
                  decoration: const InputDecoration(
                    labelText: '${S.customer} (${S.optional})',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(S.noCustomer),
                    ),
                    for (final c in customers)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (c) => ref
                      .read(actionsProvider)
                      .updateTxn(t, customerId: c, note: t.note),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: t.note,
                  decoration: const InputDecoration(labelText: S.note),
                  // Saved as typed: leaving with back must not lose it.
                  onChanged: (n) => ref
                      .read(actionsProvider)
                      .updateTxn(
                        t,
                        customerId: t.customerId,
                        note: n.isEmpty ? null : n,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => showSendSheet(context, [t]),
            icon: const Icon(LucideIcons.fileUp),
            label: const Text(S.sendToFile),
          ),
          const SizedBox(height: 4),
          SectionHeader(S.sentToFilesTitle),
          GlassCard(
            child: v.files.isEmpty
                ? Text(
                    S.notSentYet,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final f in v.files)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.fileCheck,
                                size: 18,
                                color: AppColors.positive,
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(f)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          SectionHeader(S.originalMessage),
          GlassCard(
            child: Column(
              children: [
                for (final (label, value) in [
                  (S.subject, t.subject),
                  (S.messageStatus, t.messageStatus),
                  (S.senderEmail, t.senderEmail),
                  (S.recipientEmail, t.recipientEmail),
                  (S.txnId, t.paypalTxnId),
                ])
                  if (value != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: SelectableText(
                              value,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Net (column E, USD) or PayPal fee; one gives the other for USD transfers.
class _NetCard extends ConsumerStatefulWidget {
  const _NetCard(this.v, {super.key});
  final TxnView v;
  @override
  ConsumerState<_NetCard> createState() => _NetCardState();
}

class _NetCardState extends ConsumerState<_NetCard> {
  late final _net = TextEditingController(
    text: widget.v.txn.netUsdMinor == null
        ? ''
        : formatPlain(widget.v.txn.netUsdMinor!, 'USD'),
  );
  late final _fee = TextEditingController(
    text: widget.v.txn.currency == 'USD' && widget.v.txn.feeMinor != null
        ? formatPlain(widget.v.txn.feeMinor!, 'USD')
        : '',
  );
  String? _error;

  @override
  void dispose() {
    _net.dispose();
    _fee.dispose();
    super.dispose();
  }

  /// Optional estimate from settings (percent in bps + fixed), USD only (SPEC §5.3).
  int? _estimate() {
    final t = widget.v.txn;
    final bps = int.tryParse(
      ref.watch(settingProvider('fee_est_bps')).value ?? '',
    );
    final fixed = int.tryParse(
      ref.watch(settingProvider('fee_est_fixed')).value ?? '',
    );
    if (t.currency != 'USD' || bps == null || !widget.v.needsNet) return null;
    return t.grossMinor - percentOf(t.grossMinor, bps) - (fixed ?? 0);
  }

  void _save() {
    final t = widget.v.txn;
    final net = _net.text.trim().isEmpty ? null : parseMinor(_net.text, 'USD');
    final fee = _fee.text.trim().isEmpty ? null : parseMinor(_fee.text, 'USD');
    final bad =
        (_net.text.trim().isNotEmpty && net == null) ||
        (_fee.text.trim().isNotEmpty && fee == null) ||
        (net == null && fee == null);
    setState(() => _error = bad ? S.invalidAmount : null);
    if (bad) return;
    ref
        .read(actionsProvider)
        .setNet(t, netUsd: net, fee: net == null ? fee : null);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(S.saved)));
  }

  @override
  Widget build(BuildContext context) {
    final usd = widget.v.txn.currency == 'USD';
    final est = _estimate();
    return GlassCard(
      borderColor: widget.v.needsNet
          ? AppColors.warning.withValues(alpha: 0.5)
          : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.netUsd, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(S.enterNetOrFee, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _net,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: '${S.netInput} (USD)',
                  ),
                ),
              ),
              if (usd)
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _fee,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: '${S.feeInput} (USD)',
                    ),
                  ),
                ),
            ],
          ),
          if (est != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppColors.warning),
                onPressed: () => _net.text = formatPlain(est, 'USD'),
                icon: const Icon(LucideIcons.sparkles, size: 18),
                label: Text(S.estimate(formatAmount(est, 'USD'))),
              ),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.negative)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _save, child: const Text(S.save)),
        ],
      ),
    );
  }
}
