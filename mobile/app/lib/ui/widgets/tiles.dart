import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import 'glass.dart';
import 'money.dart';

/// Square home action: icon in a tinted circle, label below.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GlassCard(
      onTap: onTap,
      radius: AppRadius.tile,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconCircle(
              icon,
              size: 42,
              color: AppColors.primaryText,
              fill: AppColors.primary.withValues(alpha: 0.16),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One transfer: round icon, sender, date and time, amount and status badge.
class TxnTile extends StatelessWidget {
  const TxnTile(
    this.view, {
    super.key,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.selecting = false,
  });
  final TxnView view;
  final VoidCallback? onTap, onLongPress;
  final bool selected, selecting;

  @override
  Widget build(BuildContext context) {
    final t = view.txn;
    final outgoing =
        t.type == 'sent' || t.type == 'refund' || t.type == 'reversal';
    final amount = view.needsNet
        ? t.grossMinor
        : (t.netUsdMinor ?? t.grossMinor);
    final currency = view.needsNet ? t.currency : 'USD';
    return Semantics(
      selected: selecting ? selected : null,
      child: GlassCard(
        onTap: onTap,
        onLongPress: onLongPress,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderColor: selected ? AppColors.primaryLight : AppColors.border,
        color: selected
            ? AppColors.primary.withValues(alpha: 0.18)
            : AppColors.surface,
        child: Row(
          children: [
            selecting
                ? IconCircle(
                    selected ? LucideIcons.circleCheckBig : LucideIcons.circle,
                    color: selected
                        ? AppColors.primaryText
                        : AppColors.textSecondary,
                  )
                : IconCircle(
                    outgoing
                        ? LucideIcons.arrowUpRight
                        : LucideIcons.arrowDownLeft,
                    color: outgoing ? AppColors.negative : AppColors.positive,
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.senderName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatDateTime(t.receivedAt),
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AmountText(
                  outgoing ? -amount.abs() : amount,
                  currency,
                  signed: true,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                StatusBadge.forTxn(view),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
