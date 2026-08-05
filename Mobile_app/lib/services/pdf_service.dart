import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/month_data.dart';
import '../models/student.dart';
import '../models/sunday_session.dart';
import '../models/year_data.dart';
import '../utils/pdf_name_columns.dart';
import '../utils/sunday_helpers.dart';

const PdfColor _primary = PdfColor.fromInt(0xFF1E3A5F);
const PdfColor _accent = PdfColor.fromInt(0xFF4A90D9);
const PdfColor _success = PdfColor.fromInt(0xFF2E7D32);
const PdfColor _warning = PdfColor.fromInt(0xFFF57C00);
const PdfColor _error = PdfColor.fromInt(0xFFC62828);
const PdfColor _surface = PdfColor.fromInt(0xFFF5F7FA);
const PdfColor _border = PdfColor.fromInt(0xFFDCE1E8);
const PdfColor _muted = PdfColor.fromInt(0xFF787878);
const PdfColor _bodyText = PdfColor.fromInt(0xFF303740);

final DateFormat _dayMonthYear = DateFormat('dd MMM yyyy');
final DateFormat _weekdayLong = DateFormat('EEEE, dd MMM yyyy');
final DateFormat _weekdayShort = DateFormat('EEE');
final DateFormat _fileDate = DateFormat('dd-MMM-yyyy');
final DateFormat _generatedAt = DateFormat('dd MMM yyyy, hh:mm a');

String _monthName(int month) => DateFormat('MMMM').format(DateTime(2024, month));

/// Options mirroring the web export: when [includeStudentTables] is false the
/// per-student detail tables and name grids are omitted.
class PdfExportOptions {
  const PdfExportOptions({this.includeStudentTables = true});

  final bool includeStudentTables;
}

class PdfService {
  PdfService._();

  static final PdfService instance = PdfService._();

  Future<void> printYearAttendance(
    YearData yearData, {
    List<Student> students = const [],
    PdfExportOptions options = const PdfExportOptions(),
  }) async {
    final doc = _createDocument();
    final allSessions = yearData.months.expand((m) => m.sundays).toList();
    final totalCame = allSessions.fold(0, (sum, s) => sum + s.cameCount);
    final totalEntries = allSessions.fold(0, (sum, s) => sum + s.totalStudents);

    final content = <pw.Widget>[
      _banner('Annual Attendance Report', 'Year ${yearData.year}'),
      pw.SizedBox(height: 12),
      _summaryLine([
        'Total Days: ${yearData.totalSessions}',
        'Total Student Entries: $totalEntries',
        'Total Students Came: $totalCame',
      ]),
      pw.SizedBox(height: 4),
      pw.Text(
        'Average Attendance: ${yearData.averageAttendance.toStringAsFixed(1)}%  |  '
        'Months: ${yearData.months.length}',
        style: const pw.TextStyle(fontSize: 10),
      ),
      pw.SizedBox(height: 12),
      _sectionTitle('Day-by-Day Student Count (All Months)'),
      _allDaysSummaryTable(allSessions),
    ];

    if (options.includeStudentTables) {
      final yearNames = _yearNameColumns(yearData);
      content
        ..add(pw.SizedBox(height: 14))
        ..add(_sectionTitle('Student Names by Month (12 Columns)'))
        ..add(_namesColumnTable(yearNames.headers, yearNames.rows));

      if (students.isNotEmpty) {
        content
          ..add(pw.SizedBox(height: 14))
          ..add(_sectionTitle('Each Student - Days Present (Full Year)'))
          ..add(_studentSummaryTable(yearData, students));
      }
    }

    content
      ..add(pw.SizedBox(height: 16))
      ..add(_sectionTitle('Detailed Day Reports', fontSize: 13));

    for (final month in yearData.months) {
      content
        ..add(pw.SizedBox(height: 10))
        ..add(_sectionTitle(_monthName(month.month), fontSize: 11));

      for (final session in month.sundays) {
        content.addAll(
          _sessionBlock(session, includeStudentTables: options.includeStudentTables),
        );
      }
    }

    doc.addPage(_buildPage(content));
    await _output(doc, 'attendance_${yearData.year}.pdf');
  }

  Future<void> printMonthAttendance(
    MonthData monthData, {
    PdfExportOptions options = const PdfExportOptions(),
  }) async {
    final doc = _createDocument();
    final mName = _monthName(monthData.month);
    final totalCame = monthData.sundays.fold(0, (sum, s) => sum + s.cameCount);
    final totalEntries = monthData.sundays.fold(0, (sum, s) => sum + s.totalStudents);

    final content = <pw.Widget>[
      _banner('Monthly Attendance Report', '$mName ${monthData.year}'),
      pw.SizedBox(height: 12),
      _summaryLine([
        'Total Days: ${monthData.sundays.length}',
        'Students Came (all days): $totalCame',
        'Avg Rate: ${monthData.averageAttendance.toStringAsFixed(0)}%',
      ]),
      pw.SizedBox(height: 4),
      pw.Text(
        'Total Present marks: ${monthData.totalPresent}  |  Total entries: $totalEntries',
        style: const pw.TextStyle(fontSize: 10),
      ),
      pw.SizedBox(height: 12),
      _sectionTitle('$mName - Day Count Summary'),
    ];

    if (options.includeStudentTables) {
      content
        ..add(pw.SizedBox(height: 6))
        ..add(_sectionTitle('NAMES (SUNDAY 1-4)', fontSize: 11))
        ..add(_monthNameBoxes(monthData));
    }

    for (final session in monthData.sundays) {
      content
        ..add(pw.SizedBox(height: 12))
        ..add(_dayCountBox(session));

      if (session.topic != null) {
        content
          ..add(pw.SizedBox(height: 6))
          ..add(pw.Text('Topic: ${session.topic}', style: const pw.TextStyle(fontSize: 9)));
      }

      if (options.includeStudentTables) {
        content
          ..add(pw.SizedBox(height: 8))
          ..add(_sectionTitle('Student Details', fontSize: 10))
          ..add(pw.SizedBox(height: 4))
          ..add(_attendanceTable(session));
      }
    }

    final topicsBlock = _topicsBlock(
      monthData.sundays,
      subtitle: '${monthData.sundays.length} sessions',
    );
    if (topicsBlock != null) {
      content
        ..add(pw.SizedBox(height: 16))
        ..add(topicsBlock);
    }

    doc.addPage(_buildPage(content));
    await _output(doc, 'attendance_${mName}_${monthData.year}.pdf');
  }

  Future<void> printSundayAttendance(
    SundaySession session,
    int year,
    int month, {
    PdfExportOptions options = const PdfExportOptions(),
  }) async {
    final doc = _createDocument();
    final mName = _monthName(month);

    final content = <pw.Widget>[
      _banner(
        'Daily Attendance Report',
        '${sessionLabel(session.date)} - ${_dayMonthYear.format(session.date)}',
      ),
      pw.SizedBox(height: 12),
      pw.Text('$mName $year', style: const pw.TextStyle(fontSize: 10)),
      pw.SizedBox(height: 10),
      _dayCountBox(session),
    ];

    if (session.topic != null) {
      content
        ..add(pw.SizedBox(height: 8))
        ..add(pw.Text('Topic: ${session.topic}', style: const pw.TextStyle(fontSize: 9)));
    }

    content
      ..add(pw.SizedBox(height: 12))
      ..add(_detailCountTable(session));

    if (options.includeStudentTables) {
      final dayNames = buildDayNameColumn(session);
      content
        ..add(pw.SizedBox(height: 14))
        ..add(_sectionTitle('Student Names (1 Column)', fontSize: 11))
        ..add(_namesColumnTable(dayNames.headers, dayNames.rows))
        ..add(pw.SizedBox(height: 14))
        ..add(_sectionTitle('Full Student List', fontSize: 11))
        ..add(pw.SizedBox(height: 4))
        ..add(_attendanceTable(session));
    }

    if (session.activities.isNotEmpty) {
      content
        ..add(pw.SizedBox(height: 14))
        ..add(_sectionTitle('Activities', fontSize: 11))
        ..add(pw.SizedBox(height: 4))
        ..add(
          pw.TableHelper.fromTextArray(
            headers: const ['Activity', 'Category', 'Duration', 'Description'],
            data: session.activities
                .map((a) => [
                      a.title,
                      a.category,
                      '${a.durationMinutes ?? 0} min',
                      a.description,
                    ])
                .toList(),
            headerStyle: _headerStyle(8),
            headerDecoration: const pw.BoxDecoration(color: _primary),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        );
    }

    doc.addPage(_buildPage(content));

    final fileName =
        'attendance_${_fileDate.format(session.date)}_${mName}_$year.pdf';
    await _output(doc, fileName);
  }

  pw.Document _createDocument() => pw.Document();

  Future<void> _output(pw.Document doc, String fileName) {
    return Printing.layoutPdf(
      onLayout: (PdfPageFormat format) => doc.save(),
      name: fileName,
    );
  }

  pw.Page _buildPage(List<pw.Widget> content) {
    return pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 32),
      footer: _footer,
      build: (context) => content,
    );
  }

  pw.Widget _footer(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border)),
      ),
      child: pw.Text(
        'Page ${context.pageNumber} of ${context.pagesCount}  |  '
        'Generated ${_generatedAt.format(DateTime.now())}',
        style: const pw.TextStyle(fontSize: 7, color: _muted),
      ),
    );
  }

  pw.Widget _banner(String title, String subtitle) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: _primary,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
              ),
            ],
          ),
          pw.Text(
            'Student Management',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
          ),
        ],
      ),
    );
  }

  pw.Widget _summaryLine(List<String> parts) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: parts
          .map((p) => pw.Text(
                p,
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ))
          .toList(),
    );
  }

  pw.Widget _sectionTitle(String text, {double fontSize = 12}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
          color: _primary,
        ),
      ),
    );
  }

  pw.TextStyle _headerStyle(double fontSize) {
    return pw.TextStyle(
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    );
  }

  pw.Widget _statChip(String label, String value, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 7, color: _muted)),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  pw.Widget _dayCountBox(SundaySession session) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: _surface,
        border: pw.Border.all(color: _primary, width: 0.5),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '${sessionLabel(session.date)} - ${_weekdayLong.format(session.date)}',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _statChip('Total', '${session.totalStudents}', _primary),
              _statChip('Came', '${session.cameCount}', _success),
              _statChip('Present', '${session.presentCount}', _success),
              _statChip('Absent', '${session.absentCount}', _error),
              _statChip('Late', '${session.lateCount}', _warning),
              _statChip('Excused', '${session.excusedCount}', _accent),
              _statChip(
                'Rate',
                '${session.attendanceRate.toStringAsFixed(0)}%',
                _primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _allDaysSummaryTable(List<SundaySession> sessions) {
    final sorted = [...sessions]..sort((a, b) => a.date.compareTo(b.date));

    final data = <List<String>>[
      for (var i = 0; i < sorted.length; i++)
        [
          '${i + 1}',
          _dayMonthYear.format(sorted[i].date),
          _weekdayShort.format(sorted[i].date),
          '${sorted[i].totalStudents}',
          '${sorted[i].cameCount}',
          '${sorted[i].presentCount}',
          '${sorted[i].absentCount}',
          '${sorted[i].lateCount}',
          '${sorted[i].excusedCount}',
          '${sorted[i].attendanceRate.toStringAsFixed(0)}%',
        ],
      [
        '',
        'TOTAL',
        '',
        '${sorted.fold(0, (s, x) => s + x.totalStudents)}',
        '${sorted.fold(0, (s, x) => s + x.cameCount)}',
        '${sorted.fold(0, (s, x) => s + x.presentCount)}',
        '${sorted.fold(0, (s, x) => s + x.absentCount)}',
        '${sorted.fold(0, (s, x) => s + x.lateCount)}',
        '${sorted.fold(0, (s, x) => s + x.excusedCount)}',
        '',
      ],
    ];

    return pw.TableHelper.fromTextArray(
      headers: const [
        '#',
        'Date',
        'Day',
        'Total',
        'Came',
        'Present',
        'Absent',
        'Late',
        'Excused',
        'Rate',
      ],
      data: data,
      headerStyle: _headerStyle(8),
      headerDecoration: const pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 7),
      cellAlignment: pw.Alignment.center,
      cellAlignments: const {0: pw.Alignment.center, 1: pw.Alignment.centerLeft},
      oddRowDecoration: const pw.BoxDecoration(color: _surface),
    );
  }

  pw.Widget _namesColumnTable(List<String> headers, List<List<String>> rows) {
    if (rows.isEmpty) {
      return pw.Text(
        'No student names recorded.',
        style: const pw.TextStyle(fontSize: 9),
      );
    }

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: _headerStyle(9),
      headerDecoration: const pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 8, color: _bodyText),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      oddRowDecoration: const pw.BoxDecoration(color: _surface),
    );
  }

  /// Four side-by-side boxes (Sunday 1-4) with the names stacked inside,
  /// matching the layout used by the web report.
  pw.Widget _monthNameBoxes(MonthData monthData) {
    final grid = buildMonthNameColumns(monthData);
    const headers = ['Sunday 1', 'Sunday 2', 'Sunday 3', 'Sunday 4'];

    final columns = List.generate(headers.length, (col) {
      return grid.rows
          .map((r) => col < r.length ? r[col].trim() : '')
          .where((name) => name.isNotEmpty)
          .toList();
    });

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.4),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _surface),
          children: headers
              .map((h) => pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      h,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: _primary,
                      ),
                    ),
                  ))
              .toList(),
        ),
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _primary),
          children: List.generate(
            headers.length,
            (_) => pw.Padding(
              padding: const pw.EdgeInsets.all(4),
              child: pw.Text(
                'Student Name',
                style: _headerStyle(9),
              ),
            ),
          ),
        ),
        pw.TableRow(
          children: columns
              .map((names) => pw.Container(
                    height: 140,
                    padding: const pw.EdgeInsets.all(4),
                    alignment: pw.Alignment.topLeft,
                    child: pw.Text(
                      names.join('\n'),
                      style: const pw.TextStyle(fontSize: 9, color: _bodyText),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  pw.Widget _attendanceTable(SundaySession session) {
    return pw.TableHelper.fromTextArray(
      headers: const ['#', 'Name', 'Class', 'Phone', 'Age', 'Address', 'Status'],
      data: [
        for (var i = 0; i < session.attendance.length; i++)
          [
            '${i + 1}',
            session.attendance[i].student.name,
            session.attendance[i].student.grade ?? '-',
            session.attendance[i].student.phone ?? '-',
            session.attendance[i].student.age?.toString() ?? '-',
            session.attendance[i].student.address ?? '-',
            session.attendance[i].status.label,
          ],
      ],
      headerStyle: _headerStyle(9),
      headerDecoration: const pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 8.5, color: _bodyText),
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: const {0: pw.Alignment.center, 4: pw.Alignment.center, 6: pw.Alignment.center},
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      oddRowDecoration: const pw.BoxDecoration(color: _surface),
      columnWidths: const {
        0: pw.FixedColumnWidth(18),
        1: pw.FlexColumnWidth(2.6),
        2: pw.FlexColumnWidth(1.4),
        3: pw.FlexColumnWidth(1.8),
        4: pw.FixedColumnWidth(26),
        5: pw.FlexColumnWidth(2.2),
        6: pw.FlexColumnWidth(1.2),
      },
    );
  }

  pw.Widget _detailCountTable(SundaySession session) {
    return pw.TableHelper.fromTextArray(
      headers: const ['Detail', 'Count'],
      data: [
        ['Total Saints Count', '${session.totalStudents}'],
        ['Present', '${session.presentCount}'],
        ['Absent', '${session.absentCount}'],
        ['Late', '${session.lateCount}'],
        ['Excused', '${session.excusedCount}'],
        ['Attendance Rate', '${session.attendanceRate.toStringAsFixed(1)}%'],
      ],
      headerStyle: _headerStyle(9),
      headerDecoration: const pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellAlignment: pw.Alignment.centerLeft,
    );
  }

  pw.Widget _studentSummaryTable(YearData yearData, List<Student> students) {
    final sessions = yearData.months.expand((m) => m.sundays).toList();

    final rows = <List<String>>[];
    var index = 0;
    for (final student in students) {
      final records = sessions
          .expand((s) => s.attendance)
          .where((r) => r.student.id == student.id)
          .toList();
      if (records.isEmpty) continue;

      final present = records.where((r) => r.status.label == 'Present').length;
      final absent = records.where((r) => r.status.label == 'Absent').length;
      final late = records.where((r) => r.status.label == 'Late').length;
      final excused = records.where((r) => r.status.label == 'Excused').length;
      final came = present + late;
      final rate = records.isEmpty ? 0.0 : (present / records.length) * 100;

      index++;
      rows.add([
        '$index',
        student.name,
        student.grade ?? '-',
        student.phone ?? '-',
        '${records.length}',
        '$present',
        '$came',
        '$absent',
        '$late',
        '$excused',
        '${rate.toStringAsFixed(0)}%',
      ]);
    }

    if (rows.isEmpty) {
      return pw.Text(
        'No student records for this year.',
        style: const pw.TextStyle(fontSize: 9),
      );
    }

    return pw.TableHelper.fromTextArray(
      headers: const [
        '#',
        'Name',
        'Class',
        'Phone',
        'Sessions',
        'Present',
        'Came',
        'Absent',
        'Late',
        'Excused',
        'Rate',
      ],
      data: rows,
      headerStyle: _headerStyle(7),
      headerDecoration: const pw.BoxDecoration(color: _primary),
      cellStyle: const pw.TextStyle(fontSize: 7),
      cellAlignment: pw.Alignment.center,
      cellAlignments: const {1: pw.Alignment.centerLeft, 3: pw.Alignment.centerLeft},
      oddRowDecoration: const pw.BoxDecoration(color: _surface),
    );
  }

  pw.Widget? _topicsBlock(List<SundaySession> sessions, {String? subtitle}) {
    final topics = sessions
        .map((s) => s.topic?.trim())
        .whereType<String>()
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (topics.isEmpty) return null;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('TOPICS', fontSize: 11),
        if (subtitle != null)
          pw.Text(subtitle, style: const pw.TextStyle(fontSize: 8, color: _muted)),
        pw.SizedBox(height: 4),
        for (final topic in topics)
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 4, bottom: 2),
            child: pw.Text('- $topic', style: const pw.TextStyle(fontSize: 9)),
          ),
      ],
    );
  }

  List<pw.Widget> _sessionBlock(
    SundaySession session, {
    required bool includeStudentTables,
  }) {
    return [
      pw.SizedBox(height: 8),
      _dayCountBox(session),
      if (session.topic != null) ...[
        pw.SizedBox(height: 4),
        pw.Text(
          'Topic: ${session.topic}',
          style: pw.TextStyle(
            fontSize: 8,
            fontStyle: pw.FontStyle.italic,
            color: _muted,
          ),
        ),
      ],
      if (includeStudentTables) ...[
        pw.SizedBox(height: 6),
        pw.Text(
          'Student Details',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        _attendanceTable(session),
      ],
    ];
  }

  ({List<String> headers, List<List<String>> rows}) _yearNameColumns(
    YearData yearData,
  ) {
    final headers = <String>[];
    final columns = <List<String>>[];

    for (var m = 1; m <= 12; m++) {
      headers.add(_monthName(m).substring(0, 3));

      final monthData = yearData.months.where((x) => x.month == m).toList();
      if (monthData.isEmpty) {
        columns.add(const []);
        continue;
      }

      final names = <String>{};
      for (final session in monthData.first.sundays) {
        names.addAll(getCameNames(session));
      }
      columns.add(names.toList()..sort());
    }

    return (headers: headers, rows: buildColumnGrid(headers, columns));
  }
}
