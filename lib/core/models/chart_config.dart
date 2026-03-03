import 'package:equatable/equatable.dart';

enum ChartTimeRange {
  days7,
  days30,
  days90,
  ytd,
  all;

  String get displayName {
    switch (this) {
      case ChartTimeRange.days7:
        return '7D';
      case ChartTimeRange.days30:
        return '30D';
      case ChartTimeRange.days90:
        return '90D';
      case ChartTimeRange.ytd:
        return 'YTD';
      case ChartTimeRange.all:
        return 'All';
    }
  }

  DateTime? get startDate {
    final now = DateTime.now();
    switch (this) {
      case ChartTimeRange.days7:
        return now.subtract(const Duration(days: 7));
      case ChartTimeRange.days30:
        return now.subtract(const Duration(days: 30));
      case ChartTimeRange.days90:
        return now.subtract(const Duration(days: 90));
      case ChartTimeRange.ytd:
        return DateTime(now.year, 1, 1);
      case ChartTimeRange.all:
        return null;
    }
  }
}

class ChartConfig extends Equatable {
  final String? amountColumnId;
  final String? groupingColumnId;
  final String? dateColumnId;
  final ChartTimeRange timeRange;
  final bool showPieChart;

  const ChartConfig({
    this.amountColumnId,
    this.groupingColumnId,
    this.dateColumnId,
    this.timeRange = ChartTimeRange.all,
    this.showPieChart = true,
  });

  ChartConfig copyWith({
    String? amountColumnId,
    String? groupingColumnId,
    String? dateColumnId,
    ChartTimeRange? timeRange,
    bool? showPieChart,
  }) {
    return ChartConfig(
      amountColumnId: amountColumnId ?? this.amountColumnId,
      groupingColumnId: groupingColumnId ?? this.groupingColumnId,
      dateColumnId: dateColumnId ?? this.dateColumnId,
      timeRange: timeRange ?? this.timeRange,
      showPieChart: showPieChart ?? this.showPieChart,
    );
  }

  @override
  List<Object?> get props => [
        amountColumnId,
        groupingColumnId,
        dateColumnId,
        timeRange,
        showPieChart,
      ];
}
