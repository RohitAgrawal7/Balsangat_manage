import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../models/edit_target.dart';
import '../services/data_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import '../utils/sunday_helpers.dart';
import '../widgets/activity_card.dart';
import '../widgets/attendance_tile.dart';
import '../widgets/breadcrumb_bar.dart';
import '../widgets/data_pdf_panel.dart';
import '../widgets/forms/activity_form.dart';
import '../widgets/session_topic_field.dart';
import '../utils/data_pdf_helpers.dart';

class SundayDetailScreen extends StatefulWidget {
  const SundayDetailScreen({
    super.key,
    required this.year,
    required this.month,
    required this.sessionDate,
  });

  final int year;
  final int month;
  final DateTime sessionDate;

  @override
  State<SundayDetailScreen> createState() => _SundayDetailScreenState();
}

class _SundayDetailScreenState extends State<SundayDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _expandedStudentId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final session = data.getSessionByDate(widget.year, widget.month, widget.sessionDate);
    if (session == null) {
      return const Scaffold(body: Center(child: Text('Session not found')));
    }

    final monthName = data.monthName(widget.month);
    final label = sessionLabel(session.date);

    return Scaffold(
      appBar: AppBar(
        title: Text(label),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export Session PDF',
            onPressed: () => _exportPdf(context, session),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(icon: const Icon(Icons.people, size: 20), text: 'Attendance (${session.totalStudents})'),
            Tab(icon: const Icon(Icons.event_note, size: 20), text: 'Activities (${session.activities.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          BreadcrumbBar(items: ['${widget.year}', monthName, label]),
          _SessionHeader(year: widget.year, month: widget.month, session: session),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DataPdfPanel(
              title: 'Data PDF Names',
              entries: [buildSessionPdfEntry(session, widget.year, widget.month, data)],
              onExport: (_) => _exportPdf(context, session),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _AttendanceTab(
                  year: widget.year,
                  month: widget.month,
                  sessionDate: widget.sessionDate,
                  expandedStudentId: _expandedStudentId,
                  onToggle: (id) => setState(() {
                    _expandedStudentId = _expandedStudentId == id ? null : id;
                  }),
                ),
                _ActivitiesTab(
                  year: widget.year,
                  month: widget.month,
                  sessionDate: widget.sessionDate,
                  activities: session.activities,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context, session) async {
    try {
      await PdfService.instance.printSundayAttendance(session, widget.year, widget.month);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }
}

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({required this.year, required this.month, required this.session});

  final int year;
  final int month;
  final dynamic session;

  @override
  Widget build(BuildContext context) {
    final data = DataService.instance;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryLight]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                '${data.formatDay(session.date)}, ${data.formatDate(session.date)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SessionTopicField(
            year: year,
            month: month,
            date: session.date,
            initialTopic: session.topic,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _HeaderStat(label: 'Present', value: '${session.presentCount}', color: Colors.greenAccent),
              _HeaderStat(label: 'Absent', value: '${session.absentCount}', color: Colors.redAccent),
              _HeaderStat(label: 'Rate', value: '${session.attendanceRate.toStringAsFixed(0)}%', color: Colors.amberAccent),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
      ],
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({
    required this.year,
    required this.month,
    required this.sessionDate,
    required this.expandedStudentId,
    required this.onToggle,
  });

  final int year;
  final int month;
  final DateTime sessionDate;
  final String? expandedStudentId;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final session = data.getSessionByDate(year, month, sessionDate);
    if (session == null || session.attendance.isEmpty) {
      return const Center(child: Text('No attendance yet. Add students from the home form.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      itemCount: session.attendance.length,
      itemBuilder: (context, index) {
        final record = session.attendance[index];
        return AttendanceTile(
          record: record,
          expanded: expandedStudentId == record.student.id,
          onToggle: () => onToggle(record.student.id),
          onPatch: ({phone, address, grade, status}) {
            data
                .patchAttendance(
                  studentId: record.student.id,
                  year: year,
                  month: month,
                  date: sessionDate,
                  phone: phone,
                  address: address,
                  grade: grade,
                  status: status,
                )
                .catchError((_) {});
          },
          onDelete: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete attendance?'),
                content: Text('Remove ${record.student.name} from this session?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                ],
              ),
            );
            if (ok == true) {
              await data.deleteAttendance(
                studentId: record.student.id,
                year: year,
                month: month,
                date: sessionDate,
              );
            }
          },
          onEditInForm: () {
            data.setEditTarget(EditTarget(
              studentId: record.student.id,
              year: year,
              month: month,
              date: sessionDate,
            ));
            Navigator.popUntil(context, (route) => route.isFirst);
          },
        );
      },
    );
  }
}

class _ActivitiesTab extends StatelessWidget {
  const _ActivitiesTab({
    required this.year,
    required this.month,
    required this.sessionDate,
    required this.activities,
  });

  final int year;
  final int month;
  final DateTime sessionDate;
  final List<Activity> activities;

  void _openForm(BuildContext context, {Activity? editing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ActivityFormSheet(
        year: year,
        month: month,
        date: sessionDate,
        editing: editing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final session = data.getSessionByDate(year, month, sessionDate);
    final list = session?.activities ?? activities;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${list.length} activities', style: TextStyle(color: Colors.grey.shade600)),
              ElevatedButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Activity'),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('No activities yet'),
                      const SizedBox(height: 8),
                      TextButton(onPressed: () => _openForm(context), child: const Text('+ Add first activity')),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final activity = list[index];
                    return ActivityCard(
                      title: activity.title,
                      description: activity.description,
                      category: activity.category,
                      durationMinutes: activity.durationMinutes,
                      onEdit: () => _openForm(context, editing: activity),
                      onDelete: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete activity?'),
                            content: Text('Delete "${activity.title}"?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await data.deleteActivity(
                            activityId: activity.id,
                            year: year,
                            month: month,
                            date: sessionDate,
                          );
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
