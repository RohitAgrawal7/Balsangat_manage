import '../models/data_pdf_entry.dart';
import '../models/month_data.dart';
import '../models/sunday_session.dart';
import '../models/year_data.dart';
import '../services/data_service.dart';
import '../utils/sunday_helpers.dart';

List<DataPdfEntry> buildYearPdfEntries(YearData yearData, DataService data) {
  final yearTopics = yearData.months
      .expand((m) => m.sundays.map((s) => s.topic).whereType<String>())
      .toSet()
      .toList();

  final entries = <DataPdfEntry>[
    DataPdfEntry(
      id: 'year-${yearData.year}',
      name: 'Year ${yearData.year} Attendance PDF',
      topics: yearTopics,
      description: '${yearData.months.length} months • ${yearData.totalSessions} sessions',
    ),
  ];

  for (final month in yearData.months) {
    final topics = month.sundays.map((s) => s.topic).whereType<String>().toSet().toList();
    entries.add(DataPdfEntry(
      id: 'month-${yearData.year}-${month.month}',
      name: '${data.monthName(month.month)} ${yearData.year} PDF',
      topics: topics,
      description: '${month.totalSessions} sessions',
    ));
  }

  return entries;
}

List<DataPdfEntry> buildMonthPdfEntries(MonthData monthData, DataService data) {
  final mName = data.monthName(monthData.month);
  final topics = monthData.sundays.map((s) => s.topic).whereType<String>().toSet().toList();

  final entries = <DataPdfEntry>[
    DataPdfEntry(
      id: 'month-${monthData.year}-${monthData.month}',
      name: '$mName ${monthData.year} PDF',
      topics: topics,
      description: '${monthData.totalSessions} sessions',
    ),
  ];

  for (final session in monthData.sundays) {
    entries.add(buildSessionPdfEntry(session, monthData.year, monthData.month, data));
  }

  return entries;
}

DataPdfEntry buildSessionPdfEntry(
  SundaySession session,
  int year,
  int month,
  DataService data,
) {
  final rawLabel = sessionLabel(session.date);
  final label = rawLabel.startsWith('Sunday')
      ? rawLabel
      : '${data.formatDay(session.date)}, ${data.formatDate(session.date)}';
  final mName = data.monthName(month);
  final topics = session.topic != null ? [session.topic!] : <String>[];

  return DataPdfEntry(
    id: 'session-$year-$month-${session.weekNumber}',
    name: '$label — $mName $year PDF',
    topics: topics,
    description: '${session.attendance.length} students • ${session.activities.length} activities',
  );
}
