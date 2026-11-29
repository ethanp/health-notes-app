import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class const MonthlyNotesChart({required final Map<String, int> monthlyStats})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sortedMonths = monthlyStats.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final maxValue = sortedMonths
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b);
    final spots = sortedMonths.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.value.toDouble());
    }).toList();

    return ECard(
      child: SizedBox(
        height: 180,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: (maxValue / 4).ceilToDouble().clamp(
                1,
                double.infinity,
              ),
              getDrawingHorizontalLine: (value) => FlLine(
                color: EColors.textMuted.withValues(alpha: 0.2),
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= sortedMonths.length) {
                      return const SizedBox.shrink();
                    }
                    final monthKey = sortedMonths[idx].key;
                    return SideTitleWidget(
                      meta: meta,
                      space: 4,
                      child: Text(
                        _monthAbbreviation(monthKey),
                        style: EText.body.tiny.muted,
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: (maxValue / 4).ceilToDouble().clamp(
                    1,
                    double.infinity,
                  ),
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: EText.body.tiny.muted,
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (sortedMonths.length - 1).toDouble(),
            minY: 0,
            maxY: maxValue.toDouble() * 1.1,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: EColors.accent,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                        radius: 4,
                        color: EColors.accent,
                        strokeWidth: 1.5,
                        strokeColor: Colors.white,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: EColors.accent.withValues(alpha: 0.1),
                ),
              ),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (spot) => EColors.backgroundLift,
                getTooltipItems: (spots) => spots.map((spot) {
                  final idx = spot.x.toInt();
                  final monthKey = sortedMonths[idx].key;
                  final count = spot.y.toInt();
                  return LineTooltipItem(
                    '$count notes\n',
                    EText.body.tiny.copyWith(
                      color: EColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      TextSpan(
                        text: _monthAbbreviationAndYear(monthKey),
                        style: EText.body.tiny.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          duration: Duration.zero,
        ),
      ),
    );
  }

  String _monthAbbreviation(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final month = int.tryParse(parts[1]);
    if (month == null) return monthKey;
    return DateFormat('MMM').format(DateTime(2000, month));
  }

  String _monthAbbreviationAndYear(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return monthKey;
    return DateFormat("MMM ''yy").format(DateTime(year, month));
  }
}
