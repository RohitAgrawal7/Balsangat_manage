import 'sunday_session.dart';

class MonthData {
  const MonthData({
    required this.month,
    required this.year,
    required this.sundays,
  });

  final int month;
  final int year;
  final List<SundaySession> sundays;

  factory MonthData.fromJson(Map<String, dynamic> json) {
    return MonthData(
      month: json['month'] as int,
      year: json['year'] as int,
      sundays: (json['sundays'] as List? ?? [])
          .map((e) => SundaySession.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  int get totalPresent =>
      sundays.fold(0, (sum, s) => sum + s.presentCount);

  int get totalSessions => sundays.length;

  double get averageAttendance {
    if (sundays.isEmpty) return 0;
    final rates = sundays.map((s) => s.attendanceRate);
    return rates.reduce((a, b) => a + b) / sundays.length;
  }

  MonthData copyWith({
    int? month,
    int? year,
    List<SundaySession>? sundays,
  }) {
    return MonthData(
      month: month ?? this.month,
      year: year ?? this.year,
      sundays: sundays ?? this.sundays,
    );
  }
}
