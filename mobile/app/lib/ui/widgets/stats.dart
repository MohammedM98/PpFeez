import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/money.dart';
import '../../l10n/strings_ar.dart';
import '../../ledger/ledger.dart';
import 'glass.dart';
import 'money.dart';

/// The eight header numbers of a sheet (SPEC §5.2), two per row. Amounts are USD.
class SummaryGrid extends StatelessWidget {
  const SummaryGrid(this.s, {super.key});
  final SheetSummary s;

  @override
  Widget build(BuildContext context) {
    final cells = <(String, int?, int?)>[
      (S.remaining, s.remaining, null),
      (S.netAfterCommission, s.netAfterCommission, null),
      (S.grossBeforeCommission, s.grossBeforeCommission, null),
      (S.commission, s.commission, null),
      (S.paymentsPaid, s.paymentsPaid, null),
      (S.paymentsCount, null, s.paymentsCount),
      (S.sentTotal, s.sentTotal, null),
      (S.transfersCount, null, s.transfersCount),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (label, amount, count) in cells)
              SizedBox(
                width: w,
                child: GlassCard(
                  radius: AppRadius.tile,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      amount != null
                          ? AmountText(
                              amount,
                              'USD',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : Text(
                              '$count',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One bar of [BarStats].
class Bar {
  const Bar(this.label, this.value);
  final String label;
  final int value; // USD minor units
}

/// Bar chart; the selected bar (the last one at first) glows and shows its value.
/// Bars run right to left, oldest at the right, to read naturally in RTL.
class BarStats extends StatefulWidget {
  const BarStats(this.bars, {super.key});
  final List<Bar> bars;

  @override
  State<BarStats> createState() => _BarStatsState();
}

class _BarStatsState extends State<BarStats> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    final sel = (_selected ?? bars.length - 1).clamp(0, bars.length - 1);
    final maxY = bars.fold<int>(0, (m, b) => b.value > m ? b.value : m);
    final total = bars.fold<int>(0, (s, b) => s + b.value);
    return Semantics(
      label: '${S.addedTransfers}: ${formatAmount(total, 'USD')}',
      child: SizedBox(
        height: 200,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: BarChart(
            duration: motion(context, 250),
            BarChartData(
              maxY: maxY == 0 ? 1 : maxY * 1.3,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                topTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (v, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        bars[bars.length - 1 - v.toInt()].label,
                        style: TextStyle(
                          fontSize: 11,
                          color: bars.length - 1 - v.toInt() == sel
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                handleBuiltInTouches: false,
                touchCallback: (event, res) {
                  final i = res?.spot?.touchedBarGroupIndex;
                  if (event is FlTapUpEvent && i != null) {
                    setState(() => _selected = bars.length - 1 - i);
                  }
                },
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppColors.primary,
                  tooltipBorderRadius: BorderRadius.circular(10),
                  tooltipPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                    formatNumber(rod.toY.round(), 'USD'),
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ),
              barGroups: [
                // Index 0 is drawn at the left: the newest bar.
                for (var x = 0; x < bars.length; x++)
                  BarChartGroupData(
                    x: x,
                    showingTooltipIndicators: bars.length - 1 - x == sel
                        ? [0]
                        : [],
                    barRods: [
                      BarChartRodData(
                        toY: bars[bars.length - 1 - x].value.toDouble(),
                        width: 22,
                        borderRadius: BorderRadius.circular(8),
                        gradient: bars.length - 1 - x == sel
                            ? const LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryLight,
                                ],
                              )
                            : null,
                        color: AppColors.primary.withValues(alpha: 0.28),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
