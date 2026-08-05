import '../models/attendance_status.dart';
import '../models/month_data.dart';
import '../models/sunday_session.dart';
import '../models/year_data.dart';
import '../services/data_service.dart';
import '../utils/sunday_helpers.dart';

List<String> getCameNames(SundaySession session) {
  return session.attendance
      .where((r) =>
          r.status == AttendanceStatus.present || r.status == AttendanceStatus.late)
      .map((r) => r.student.name)
      .toList()
    ..sort();
}

List<List<String>> buildColumnGrid(List<String> headers, List<List<String>> columns) {
  final maxRows = columns.isEmpty ? 1 : columns.map((c) => c.length).reduce((a, b) => a > b ? a : b);
  final rows = <List<String>>[];
  for (var i = 0; i < maxRows; i++) {
    rows.add(columns.map((col) => i < col.length ? col[i] : '').toList());
  }
  return rows;
}

({List<String> headers, List<List<String>> rows}) buildYearNameColumns(
  YearData yearData,
  DataService data,
) {
  final headers = <String>[];
  final columns = <List<String>>[];

  for (var m = 1; m <= 12; m++) {
    final monthData = yearData.months.where((x) => x.month == m).firstOrNull;
    headers.add(data.monthName(m).substring(0, 3));

    if (monthData == null) {
      columns.add([]);
      continue;
    }

    final names = <String>{};
    for (final session in monthData.sundays) {
      names.addAll(getCameNames(session));
    }
    columns.add(names.toList()..sort());
  }

  return (headers: headers, rows: buildColumnGrid(headers, columns));
}

({List<String> headers, List<List<String>> rows}) buildMonthNameColumns(
  MonthData monthData,
) {
  final sorted = [...monthData.sundays]..sort((a, b) => a.date.compareTo(b.date));
  final sessions = <SundaySession?>[...sorted];
  while (sessions.length < 4) {
    sessions.add(null);
  }
  sessions.length = 4;

  final headers = <String>[];
  final columns = <List<String>>[];

  for (var i = 0; i < 4; i++) {
    final s = sessions[i];
    final label = s != null ? sessionLabel(s.date) : 'Week ${i + 1}';
    headers.add(label.length > 8 ? label.substring(0, 8) : label);
    columns.add(s != null ? getCameNames(s) : []);
  }

  return (headers: headers, rows: buildColumnGrid(headers, columns));
}

({List<String> headers, List<List<String>> rows}) buildDayNameColumn(SundaySession session) {
  final names = getCameNames(session);
  return (headers: ['Student Name'], rows: names.map((n) => [n]).toList());
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull {
    final it = iterator;
    if (!it.moveNext()) return null;
    return it.current;
  }
}
