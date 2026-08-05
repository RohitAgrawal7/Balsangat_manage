enum AttendanceStatus {
  present('Present', 'P'),
  absent('Absent', 'A'),
  late('Late', 'L'),
  excused('Excused', 'E');

  const AttendanceStatus(this.label, this.shortCode);
  final String label;
  final String shortCode;

  static AttendanceStatus fromApi(String value) {
    return AttendanceStatus.values.firstWhere(
      (s) => s.name == value.toLowerCase(),
      orElse: () => AttendanceStatus.present,
    );
  }
}
