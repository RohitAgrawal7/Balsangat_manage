import '../models/sunday_session.dart';

int getSundayWeekNumber(DateTime date) {
  if (date.weekday != DateTime.sunday) return date.day;
  var count = 0;
  var cursor = DateTime(date.year, date.month, 1);
  final target = DateTime(date.year, date.month, date.day);

  while (!cursor.isAfter(target)) {
    if (cursor.weekday == DateTime.sunday) count++;
    cursor = cursor.add(const Duration(days: 1));
  }

  return count == 0 ? date.day : count;
}

bool isSunday(DateTime date) => date.weekday == DateTime.sunday;

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

SundaySession createEmptySession(DateTime date) {
  return SundaySession(
    weekNumber: getSundayWeekNumber(date),
    date: DateTime(date.year, date.month, date.day),
    attendance: const [],
    activities: const [],
    topic: isSunday(date) ? 'Sunday Session' : 'Attendance Session',
  );
}

String toDateKey(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

DateTime parseDateKey(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

String sessionLabel(DateTime date) {
  if (isSunday(date)) return 'Sunday ${getSundayWeekNumber(date)}';
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  return '${days[date.weekday % 7]}, ${date.day}';
}
