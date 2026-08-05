import 'attendance_status.dart';
import 'student.dart';

class AttendanceRecord {
  const AttendanceRecord({
    required this.student,
    required this.status,
    this.notes,
  });

  final Student student;
  final AttendanceStatus status;
  final String? notes;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      student: Student.fromJson(Map<String, dynamic>.from(json['student'] as Map)),
      status: AttendanceStatus.fromApi(json['status'] as String? ?? 'present'),
      notes: json['notes'] as String?,
    );
  }

  AttendanceRecord copyWith({
    Student? student,
    AttendanceStatus? status,
    String? notes,
  }) {
    return AttendanceRecord(
      student: student ?? this.student,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }
}
