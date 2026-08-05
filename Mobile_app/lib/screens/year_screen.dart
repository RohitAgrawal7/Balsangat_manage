import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/data_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import '../utils/sunday_helpers.dart';
import '../widgets/breadcrumb_bar.dart';
import '../widgets/data_pdf_panel.dart';
import '../widgets/session_topic_field.dart';
import '../utils/data_pdf_helpers.dart';
import 'sunday_detail_screen.dart';

class YearScreen extends StatelessWidget {
  const YearScreen({super.key, required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final yearData = data.getYear(year);
    if (yearData == null) {
      return const Scaffold(body: Center(child: Text('Year not found')));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Year $year'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export Year PDF',
            onPressed: () => _exportPdf(context, yearData, isMonth: false),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BreadcrumbBar(items: ['$year']),
            _YearSummary(yearData: yearData),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: DataPdfPanel(
                title: 'Data PDF Names',
                entries: buildYearPdfEntries(yearData, data),
                onExport: (entry) {
                  if (entry.id.startsWith('month-')) {
                    final parts = entry.id.split('-');
                    final m = int.parse(parts[2]);
                    final md = yearData.months.where((x) => x.month == m).firstOrNull;
                    if (md != null) _exportPdf(context, md, isMonth: true);
                  } else {
                    _exportPdf(context, yearData, isMonth: false);
                  }
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Select Month',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primary),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.3,
              ),
              itemCount: yearData.months.length,
              itemBuilder: (context, index) {
                final month = yearData.months[index];
                return _MonthCard(
                  monthName: data.monthName(month.month),
                  sundayCount: month.totalSessions,
                  avgAttendance: month.averageAttendance,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MonthScreen(year: year, month: month.month),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context, dynamic data, {required bool isMonth}) async {
    try {
      if (isMonth) {
        await PdfService.instance.printMonthAttendance(data);
      } else {
        await PdfService.instance.printYearAttendance(data);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }
}

class MonthScreen extends StatelessWidget {
  const MonthScreen({super.key, required this.year, required this.month});

  final int year;
  final int month;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final monthData = data.getMonth(year, month);
    if (monthData == null) {
      return const Scaffold(body: Center(child: Text('Month not found')));
    }

    final monthName = data.monthName(month);
    final sortedSessions = [...monthData.sundays]..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      appBar: AppBar(
        title: Text('$monthName $year'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export Month PDF',
            onPressed: () => _exportPdf(context, monthData),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BreadcrumbBar(items: ['$year', monthName]),
            _MonthSummary(monthData: monthData),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: DataPdfPanel(
                title: 'Data PDF Names',
                entries: buildMonthPdfEntries(monthData, data),
                onExport: (entry) {
                  if (entry.id.startsWith('session-')) {
                    final session = monthData.sundays.where(
                      (s) => 'session-$year-$month-${s.weekNumber}' == entry.id,
                    ).firstOrNull;
                    if (session != null) {
                      _exportSessionPdf(context, session);
                    }
                  } else {
                    _exportPdf(context, monthData);
                  }
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Attendance Sessions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primary),
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: sortedSessions.length,
              itemBuilder: (context, index) {
                final session = sortedSessions[index];
                final rate = session.totalStudents == 0 ? 0.0 : session.presentCount / session.totalStudents;
                final label = sessionLabel(session.date);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SundayDetailScreen(
                                year: year,
                                month: month,
                                sessionDate: session.date,
                              ),
                            ),
                          );
                        },
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${session.date.day}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                              ),
                              Text(
                                isSunday(session.date) ? 'SUN' : 'DAY',
                                style: TextStyle(fontSize: 8, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${data.formatDay(session.date)}, ${data.formatDate(session.date)}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${session.presentCount}/${session.totalStudents}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.success),
                            ),
                            Text('${(rate * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.event_note, size: 12, color: Colors.grey.shade500),
                                Text(' ${session.activities.length}', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: SessionTopicField(
                          year: year,
                          month: month,
                          date: session.date,
                          initialTopic: session.topic,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context, monthData) async {
    try {
      await PdfService.instance.printMonthAttendance(monthData);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }

  Future<void> _exportSessionPdf(BuildContext context, session) async {
    try {
      await PdfService.instance.printSundayAttendance(session, year, month);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }
}

class _YearSummary extends StatelessWidget {
  const _YearSummary({required this.yearData});
  final dynamic yearData;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryLight]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryItem(label: 'Months', value: '${yearData.months.length}'),
          _SummaryItem(label: 'Sessions', value: '${yearData.totalSessions}'),
          _SummaryItem(label: 'Avg %', value: '${yearData.averageAttendance.toStringAsFixed(0)}%'),
        ],
      ),
    );
  }
}

class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.monthData});
  final dynamic monthData;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Item(icon: Icons.event, label: 'Sessions', value: '${monthData.totalSessions}'),
          _Item(icon: Icons.check_circle, label: 'Present', value: '${monthData.totalPresent}'),
          _Item(icon: Icons.percent, label: 'Avg', value: '${monthData.averageAttendance.toStringAsFixed(0)}%'),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.accent, size: 20),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.monthName,
    required this.sundayCount,
    required this.avgAttendance,
    required this.onTap,
  });

  final String monthName;
  final int sundayCount;
  final double avgAttendance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.date_range, color: AppTheme.accent, size: 28),
              const SizedBox(height: 8),
              Text(monthName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primary)),
              const SizedBox(height: 4),
              Text('$sundayCount sessions', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              const Spacer(),
              LinearProgressIndicator(
                value: avgAttendance / 100,
                backgroundColor: Colors.grey.shade200,
                color: AppTheme.success,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 4),
              Text('${avgAttendance.toStringAsFixed(0)}% attendance', style: const TextStyle(fontSize: 11, color: AppTheme.success)),
            ],
          ),
        ),
      ),
    );
  }
}
