import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../l10n/strings_ar.dart';

/// An amount, always through [formatAmount]: Latin tabular digits, LTR inside RTL.
class AmountText extends StatelessWidget {
  const AmountText(
    this.minor,
    this.currency, {
    super.key,
    this.style,
    this.color,
    this.signed = false,
    this.showCurrency = true,
  });
  final int minor;
  final String currency;
  final TextStyle? style;
  final Color? color;

  /// Prefix `+` for positive values.
  final bool signed;
  final bool showCurrency;

  @override
  Widget build(BuildContext context) {
    final body = showCurrency
        ? formatAmount(minor, currency)
        : formatNumber(minor, currency);
    final text = signed && minor > 0 ? '+$body' : body;
    return Text(
      text,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (style ?? DefaultTextStyle.of(context).style).copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Status shown with an icon and words, never colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.icon, this.label, this.color, {super.key});
  final IconData icon;
  final String label;
  final Color color;

  /// Needs net wins (it blocks sending), then sent / not sent.
  factory StatusBadge.forTxn(TxnView v) {
    if (v.needsNet) {
      return const StatusBadge(
        LucideIcons.circleAlert,
        S.needsNet,
        AppColors.warning,
      );
    }
    if (v.sent) {
      return StatusBadge(
        LucideIcons.circleCheck,
        S.sentToFiles(v.files.length),
        AppColors.positive,
      );
    }
    return const StatusBadge(
      LucideIcons.circleDashed,
      S.unsent,
      AppColors.textSecondary,
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}
