import 'activity.dart';
import 'attendance_record.dart';
import 'attendance_status.dart';
import '../utils/sunday_helpers.dart';

class SundaySession {
  const SundaySession({
    required this.weekNumber,
    required this.date,
    required this.attendance,
    required this.activities,
    this.topic,
  });

  final int weekNumber;
  final DateTime date;
  final List<AttendanceRecord> attendance;
  final List<Activity> activities;
  final String? topic;

  factory SundaySession.fromJson(Map<String, dynamic> json) {
    final dateRaw = json['date'];
    final date = dateRaw is String
        ? parseDateKey(dateRaw)
        : DateTime.tryParse('$dateRaw') ?? DateTime.now();

    return SundaySession(
      weekNumber: json['weekNumber'] as int? ?? date.day,
      date: DateTime(date.year, date.month, date.day),
      attendance: (json['attendance'] as List? ?? [])
          .map((e) => AttendanceRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      activities: (json['activities'] as List? ?? [])
          .map((e) => Activity.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      topic: json['topic'] as String?,
    );
  }

  int get presentCount =>
      attendance.where((r) => r.status == AttendanceStatus.present).length;

  int get absentCount =>
      attendance.where((r) => r.status == AttendanceStatus.absent).length;

  int get lateCount =>
      attendance.where((r) => r.status == AttendanceStatus.late).length;

  int get excusedCount =>
      attendance.where((r) => r.status == AttendanceStatus.excused).length;

  int get cameCount => presentCount + lateCount;

  int get totalStudents => attendance.length;

  double get attendanceRate =>
      totalStudents == 0 ? 0 : (presentCount / totalStudents) * 100;

  SundaySession copyWith({
    int? weekNumber,
    DateTime? date,
    List<AttendanceRecord>? attendance,
    List<Activity>? activities,
    String? topic,
    bool clearTopic = false,
  }) {
    return SundaySession(
      weekNumber: weekNumber ?? this.weekNumber,
      date: date ?? this.date,
      attendance: attendance ?? this.attendance,
      activities: activities ?? this.activities,
      topic: clearTopic ? null : (topic ?? this.topic),
    );
  }
}
