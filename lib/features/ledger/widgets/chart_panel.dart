import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/engine/computation_engine.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/utils/number_parser.dart';

class ChartPanel extends ConsumerStatefulWidget {
  final String ledgerId;

  const ChartPanel({super.key, required this.ledgerId});

  @override
  ConsumerState<ChartPanel> createState() => _ChartPanelState();
}

class _ChartPanelState extends ConsumerState<ChartPanel> {
  Timer? _debounceTimer;
  ComputationResult? _debouncedResult;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final computation = ref.watch(computationResultProvider(widget.ledgerId));
    final chartConfig = ref.watch(chartConfigProvider(widget.ledgerId));
    final columnsAsync = ref.watch(ledgerColumnsProvider(widget.ledgerId));
    final columns = columnsAsync.value ?? [];

    // Debounce: update chart data after 200ms of no changes
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() => _debouncedResult = computation);
      }
    });

    final displayResult = _debouncedResult ?? computation;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Chart settings
          _ChartSettingsBar(
            ledgerId: widget.ledgerId,
            columns: columns,
            chartConfig: chartConfig,
          ),
          const SizedBox(height: 16),

          // Line chart: cumulative spend over time
          if (displayResult.cumulativeOverTime.isNotEmpty) ...[
            _SectionHeader(title: 'Cumulative Spend Over Time'),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: _CumulativeLineChart(
                  entries: displayResult.cumulativeOverTime),
            ),
            const SizedBox(height: 24),
          ],

          // Bar chart: total by category
          if (displayResult.categoryTotals.isNotEmpty) ...[
            _SectionHeader(title: 'Total by Category'),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: _CategoryBarChart(
                  categoryTotals: displayResult.categoryTotals),
            ),
            const SizedBox(height: 24),
          ],

          // Pie chart: share by category
          if (chartConfig.showPieChart &&
              displayResult.categoryTotals.isNotEmpty) ...[
            _SectionHeader(title: 'Category Share'),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: _CategoryPieChart(
                  categoryTotals: displayResult.categoryTotals),
            ),
          ],

          if (displayResult.cumulativeOverTime.isEmpty &&
              displayResult.categoryTotals.isEmpty)
            Padding(
              padding: const EdgeInsets.all(48),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bar_chart,
                        size: 64,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text(
                      'No chart data yet.\nAdd rows with dates and amounts to see charts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _ChartSettingsBar extends ConsumerWidget {
  final String ledgerId;
  final List<ColumnDefinition> columns;
  final ChartConfig chartConfig;

  const _ChartSettingsBar({
    required this.ledgerId,
    required this.columns,
    required this.chartConfig,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Time range filter
            ...ChartTimeRange.values.map((range) {
              final isSelected = chartConfig.timeRange == range;
              return FilterChip(
                label: Text(range.displayName),
                selected: isSelected,
                onSelected: (_) {
                  ref
                      .read(chartConfigProvider(ledgerId).notifier)
                      .setTimeRange(range);
                },
                visualDensity: VisualDensity.compact,
              );
            }),
            const SizedBox(width: 8),
            // Amount column picker
            if (columns.where((c) => c.type.isNumeric).length > 1)
              DropdownButton<String>(
                value: chartConfig.amountColumnId,
                isDense: true,
                underline: const SizedBox.shrink(),
                hint: const Text('Amount col'),
                items: columns
                    .where((c) => c.type.isNumeric)
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name, style: const TextStyle(fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (value) {
                  ref
                      .read(chartConfigProvider(ledgerId).notifier)
                      .setAmountColumn(value);
                },
              ),
            // Grouping column picker
            DropdownButton<String>(
              value: chartConfig.groupingColumnId,
              isDense: true,
              underline: const SizedBox.shrink(),
              hint: const Text('Group by'),
              items: columns
                  .where((c) =>
                      c.type == ColumnType.category ||
                      c.type == ColumnType.text)
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name, style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (value) {
                ref
                    .read(chartConfigProvider(ledgerId).notifier)
                    .setGroupingColumn(value);
              },
            ),
            // Toggle pie chart
            FilterChip(
              label: const Text('Pie'),
              selected: chartConfig.showPieChart,
              onSelected: (_) {
                ref
                    .read(chartConfigProvider(ledgerId).notifier)
                    .togglePieChart();
              },
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────
// Cumulative Line Chart
// ────────────────────────────────────────────────────────────

class _CumulativeLineChart extends StatelessWidget {
  final List<CumulativeEntry> entries;

  const _CumulativeLineChart({required this.entries});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (entries.isEmpty) return const SizedBox.shrink();

    final spots = entries.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.cumulativeValue);
    }).toList();

    final minY = spots.map((s) => s.y).reduce(math.min);
    final maxY = spots.map((s) => s.y).reduce(math.max);
    final yRange = maxY - minY;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: yRange > 0 ? yRange / 5 : 1,
              getDrawingHorizontalLine: (value) => FlLine(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 60,
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        _formatAxisValue(value),
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: math.max(1, entries.length / 6).roundToDouble(),
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                    final date = entries[idx].date;
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        DateFormat.MMMd().format(date),
                        style: TextStyle(
                          fontSize: 9,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.2,
                color: colorScheme.primary,
                barWidth: 2.5,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: entries.length < 30,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                    radius: 3,
                    color: colorScheme.primary,
                    strokeWidth: 1.5,
                    strokeColor: colorScheme.surface,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: colorScheme.primary.withValues(alpha: 0.1),
                ),
              ),
            ],
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) {
                  return spots.map((spot) {
                    final idx = spot.spotIndex;
                    final entry = entries[idx];
                    return LineTooltipItem(
                      '${DateFormat.yMMMd().format(entry.date)}\n${NumberParser.formatCurrency(entry.cumulativeValue)}',
                      TextStyle(
                        color: colorScheme.onPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  }).toList();
                },
              ),
            ),
            minY: minY - yRange * 0.1,
            maxY: maxY + yRange * 0.1,
          ),
        ),
      ),
    );
  }

  String _formatAxisValue(double value) {
    if (value.abs() >= 1000000) {
      return '\$${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '\$${(value / 1000).toStringAsFixed(1)}K';
    }
    return '\$${value.toStringAsFixed(0)}';
  }
}

// ────────────────────────────────────────────────────────────
// Category Bar Chart
// ────────────────────────────────────────────────────────────

class _CategoryBarChart extends StatelessWidget {
  final Map<String, double> categoryTotals;

  const _CategoryBarChart({required this.categoryTotals});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final entries = categoryTotals.entries.toList();

    if (entries.isEmpty) return const SizedBox.shrink();

    final colors = _generateColors(entries.length, colorScheme);
    final maxVal =
        entries.map((e) => e.value.abs()).reduce(math.max);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxVal * 1.15,
            minY: 0,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (value) => FlLine(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                strokeWidth: 1,
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 50,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      _formatAxisValue(value),
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= entries.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        entries[idx].key,
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  },
                ),
              ),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            barGroups: entries.asMap().entries.map((mapEntry) {
              final index = mapEntry.key;
              final entry = mapEntry.value;
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: entry.value.abs(),
                    color: colors[index],
                    width: math.max(8, 40 / entries.length),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              );
            }).toList(),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  return BarTooltipItem(
                    '${entries[groupIndex].key}\n${NumberParser.formatCurrency(entries[groupIndex].value)}',
                    TextStyle(
                      color: colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatAxisValue(double value) {
    if (value.abs() >= 1000000) {
      return '\$${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '\$${(value / 1000).toStringAsFixed(1)}K';
    }
    return '\$${value.toStringAsFixed(0)}';
  }
}

// ────────────────────────────────────────────────────────────
// Category Pie Chart
// ────────────────────────────────────────────────────────────

class _CategoryPieChart extends StatelessWidget {
  final Map<String, double> categoryTotals;

  const _CategoryPieChart({required this.categoryTotals});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final entries = categoryTotals.entries.toList();

    if (entries.isEmpty) return const SizedBox.shrink();

    final total = entries.map((e) => e.value.abs()).fold(0.0, (a, b) => a + b);
    final colors = _generateColors(entries.length, colorScheme);

    return Card(
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: entries.asMap().entries.map((mapEntry) {
                  final index = mapEntry.key;
                  final entry = mapEntry.value;
                  final percentage =
                      total > 0 ? (entry.value.abs() / total * 100) : 0.0;
                  return PieChartSectionData(
                    value: entry.value.abs(),
                    title: '${percentage.toStringAsFixed(0)}%',
                    color: colors[index],
                    radius: 50,
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Legend
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: entries.asMap().entries.map((mapEntry) {
                  final index = mapEntry.key;
                  final entry = mapEntry.value;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: colors[index],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────
// Helper: generate N distinct colors
// ────────────────────────────────────────────────────────────

List<Color> _generateColors(int count, ColorScheme colorScheme) {
  if (count <= 0) return [];
  final baseColors = [
    colorScheme.primary,
    colorScheme.tertiary,
    colorScheme.secondary,
    const Color(0xFF00897B),
    const Color(0xFFFF7043),
    const Color(0xFFAB47BC),
    const Color(0xFF42A5F5),
    const Color(0xFFFFCA28),
    const Color(0xFFEF5350),
    const Color(0xFF66BB6A),
    const Color(0xFF7E57C2),
    const Color(0xFF26C6DA),
  ];
  return List.generate(
    count,
    (i) => baseColors[i % baseColors.length],
  );
}
