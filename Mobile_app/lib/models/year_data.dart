import 'month_data.dart';

class YearData {
  const YearData({
    required this.year,
    required this.months,
  });

  final int year;
  final List<MonthData> months;

  factory YearData.fromJson(Map<String, dynamic> json) {
    return YearData(
      year: json['year'] as int,
      months: (json['months'] as List? ?? [])
          .map((e) => MonthData.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  int get totalSessions =>
      months.fold(0, (sum, m) => sum + m.totalSessions);

  double get averageAttendance {
    if (months.isEmpty) return 0;
    final rates = months.map((m) => m.averageAttendance);
    return rates.reduce((a, b) => a + b) / months.length;
  }

  YearData copyWith({
    int? year,
    List<MonthData>? months,
  }) {
    return YearData(
      year: year ?? this.year,
      months: months ?? this.months,
    );
  }
}
