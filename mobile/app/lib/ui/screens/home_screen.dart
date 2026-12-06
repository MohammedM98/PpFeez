import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/glass.dart';
import '../widgets/money.dart';
import '../widgets/sheet.dart';
import '../widgets/tiles.dart';
import 'account_screen.dart' show showUpdateDialog;
import 'shell.dart';
import 'transfers_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(txnViewsProvider).value ?? const [];
    final name = ref.watch(settingProvider('owner_name')).value;
    final update = ref.watch(updateProvider).value;
    final needsNet = txns.where((v) => v.needsNet).length;
    final alerts = needsNet + (update == null ? 0 : 1);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, navBarSpace),
        children: [
          Row(
            children: [
              const IconCircle(LucideIcons.user, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  S.hello(name?.isNotEmpty == true ? name! : S.owner),
                  style: Theme.of(context).textTheme.titleLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: S.search,
                onPressed: () {
                  ref.read(transferFilterProvider.notifier).set(TxnFilter.all);
                  context.go('/transfers');
                },
                icon: const Icon(LucideIcons.search),
              ),
              IconButton(
                tooltip: '${S.alerts} ($alerts)',
                onPressed: () => _showAlerts(context, ref, needsNet),
                icon: Badge(
                  isLabelVisible: alerts > 0,
                  label: Text('$alerts'),
                  child: const Icon(LucideIcons.bell),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _BalanceCard(),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, a) in [
                  (LucideIcons.download, S.pull, () => showPullSheet(context)),
                  (
                    LucideIcons.fileUp,
                    S.sendToFile,
                    () {
                      ref
                          .read(transferFilterProvider.notifier)
                          .set(TxnFilter.unsent);
                      context.go('/transfers');
                    },
                  ),
                  (
                    LucideIcons.wallet,
                    S.recordPayment,
                    () => context.push('/payment'),
                  ),
                  (
                    LucideIcons.folderOpen,
                    S.navFiles,
                    () => context.go('/files'),
                  ),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: ActionTile(icon: a.$1, label: a.$2, onTap: a.$3),
                  ),
                ],
              ],
            ),
          ),
          SectionHeader(
            S.latestTransfers,
            action: S.seeAll,
            onAction: () => context.go('/transfers'),
          ),
          if (txns.isEmpty)
            const EmptyState(
              icon: LucideIcons.inbox,
              title: S.noTransfers,
              hint: S.noTransfersHint,
            ),
          for (final v in txns.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TxnTile(v, onTap: () => context.push('/txn/${v.txn.id}')),
            ),
        ],
      ),
    );
  }

  void _showAlerts(BuildContext context, WidgetRef ref, int needsNet) {
    final update = ref.read(updateProvider).value;
    showAppSheet<void>(
      context,
      (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.alerts, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (needsNet == 0 && update == null)
              const EmptyState(icon: LucideIcons.bellOff, title: S.noAlerts),
            if (needsNet > 0)
              ListTile(
                leading: const Icon(
                  LucideIcons.circleAlert,
                  color: AppColors.warning,
                ),
                title: Text(S.needsNetAlert(needsNet)),
                onTap: () {
                  Navigator.pop(ctx);
                  ref
                      .read(transferFilterProvider.notifier)
                      .set(TxnFilter.needsNet);
                  context.go('/transfers');
                },
              ),
            if (update != null)
              ListTile(
                leading: const Icon(
                  LucideIcons.circleArrowDown,
                  color: AppColors.primaryText,
                ),
                title: Text(S.updateAlert(update.version)),
                onTap: () {
                  Navigator.pop(ctx);
                  showUpdateDialog(context, ref, update);
                },
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(totalsProvider).value ?? const {};
    final total = totals.values.fold<int>(0, (a, b) => a + b);
    final week = clock.now().toUtc().subtract(const Duration(days: 7));
    final txns = ref.watch(txnViewsProvider).value ?? const [];
    final weekIn = txns
        .where(
          (v) =>
              v.txn.type == 'received' &&
              DateTime.parse(v.txn.receivedAt).isAfter(week),
        )
        .fold<int>(0, (s, v) => s + (v.txn.netUsdMinor ?? 0));
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.totalRemaining,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AmountText(
              total,
              'USD',
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                LucideIcons.trendingUp,
                S.thisWeek,
                AppColors.positive,
              ),
              AmountText(
                weekIn,
                'USD',
                signed: true,
                color: AppColors.positive,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (totals.length > 1) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final e in totals.entries)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${S.sheetName(e.key)}  ',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      AmountText(
                        e.value,
                        'USD',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
