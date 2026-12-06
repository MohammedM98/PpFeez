import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/tiles.dart';
import 'send_sheet.dart';
import 'shell.dart';

enum TxnFilter { all, unsent, sent, needsNet }

class TransferFilter extends Notifier<TxnFilter> {
  @override
  TxnFilter build() => TxnFilter.unsent;
  void set(TxnFilter f) => state = f;
}

/// Shared so home can open this tab on a given filter.
final transferFilterProvider = NotifierProvider<TransferFilter, TxnFilter>(
  TransferFilter.new,
);

bool _matches(TxnView v, TxnFilter f, String q) {
  final ok = switch (f) {
    TxnFilter.all => true,
    TxnFilter.unsent => !v.sent,
    TxnFilter.sent => v.sent,
    TxnFilter.needsNet => v.needsNet,
  };
  if (!ok || q.isEmpty) return ok;
  final t = v.txn;
  return [
    t.senderName,
    t.senderEmail ?? '',
    t.paypalTxnId,
  ].any((s) => s.toLowerCase().contains(q));
}

class TransfersScreen extends ConsumerStatefulWidget {
  const TransfersScreen({super.key});
  @override
  ConsumerState<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends ConsumerState<TransfersScreen> {
  final _selected = <int>{};
  var _query = '';

  void _toggle(int id) {
    HapticFeedback.selectionClick();
    setState(
      () => _selected.contains(id) ? _selected.remove(id) : _selected.add(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(transferFilterProvider);
    final all = ref.watch(txnViewsProvider).value ?? const [];
    final shown = all
        .where((v) => _matches(v, filter, _query.toLowerCase()))
        .toList();
    // Only what is on screen can be sent: a filter or search hides → unselects.
    _selected.retainAll({for (final v in shown) v.txn.id});
    final selecting = _selected.isNotEmpty;
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      SizedBox(
                        height: 56,
                        child: selecting
                            ? Row(
                                children: [
                                  IconButton(
                                    tooltip: S.clearSelection,
                                    onPressed: () => setState(_selected.clear),
                                    icon: const Icon(LucideIcons.x),
                                  ),
                                  Expanded(
                                    child: Text(
                                      S.selectedCount(_selected.length),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _selected.addAll(
                                        shown.map((v) => v.txn.id),
                                      ),
                                    ),
                                    child: const Text(S.selectAll),
                                  ),
                                ],
                              )
                            : Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  S.navTransfers,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                      ),
                      TextField(
                        onChanged: (q) => setState(() => _query = q.trim()),
                        decoration: const InputDecoration(
                          hintText: S.searchHint,
                          prefixIcon: Icon(LucideIcons.search),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedPills(
                        values: TxnFilter.values,
                        labels: const [
                          S.filterAll,
                          S.filterUnsent,
                          S.filterSent,
                          S.filterNeedsNet,
                        ],
                        selected: filter,
                        onChanged: ref
                            .read(transferFilterProvider.notifier)
                            .set,
                      ),
                      const SizedBox(height: 6),
                      if (!selecting && shown.isNotEmpty)
                        Text(
                          S.longPressHint,
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
                if (shown.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(
                      icon: LucideIcons.inbox,
                      title: S.noTransfers,
                      hint: S.noTransfersHint,
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    navBarSpace + (selecting ? 72 : 0),
                  ),
                  sliver: SliverList.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final v = shown[i];
                      return TxnTile(
                        v,
                        selecting: selecting,
                        selected: _selected.contains(v.txn.id),
                        onLongPress: () => _toggle(v.txn.id),
                        onTap: selecting
                            ? () => _toggle(v.txn.id)
                            : () => context.push('/txn/${v.txn.id}'),
                      );
                    },
                  ),
                ),
              ],
            ),
            if (selecting)
              PositionedDirectional(
                start: 16,
                end: 16,
                bottom: navBarSpace - 8,
                child: FilledButton.icon(
                  icon: const Icon(LucideIcons.fileUp),
                  label: Text(S.sendN(_selected.length)),
                  onPressed: () async {
                    final txns = [
                      for (final v in shown)
                        if (_selected.contains(v.txn.id)) v.txn,
                    ];
                    final sent = await showSendSheet(context, txns);
                    if (sent && mounted) setState(_selected.clear);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
