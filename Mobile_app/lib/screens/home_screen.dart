import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import '../widgets/forms/attendance_form.dart';
import '../widgets/stat_card.dart';
import 'year_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final auth = context.watch<AuthService>();
    final years = data.years;
    final totalStudents = data.students.length;
    final totalSessions = years.fold<int>(0, (sum, y) => sum + y.totalSessions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bal Sangat Management Sewa'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: data.loading ? null : () => data.loadBootstrap(),
          ),
          if (years.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Export Latest Year PDF',
              onPressed: () => _exportLatestYear(context, years.first.year),
            ),
          PopupMenuButton<String>(
            tooltip: 'Account',
            onSelected: (value) async {
              if (value == 'logout') {
                await context.read<AuthService>().logout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Text(
                  auth.username ?? 'Signed in',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: AppTheme.error),
                    SizedBox(width: 8),
                    Text('Sign out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: data.loading && !data.loaded
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => data.loadBootstrap(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Attendance & Activities',
                            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            auth.username != null
                                ? 'Signed in as ${auth.username}'
                                : 'Add attendance • Auto-fill students • Track sessions',
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    if (data.loadError != null)
                      MaterialBanner(
                        content: Text(data.loadError!),
                        backgroundColor: AppTheme.error.withOpacity(0.1),
                        actions: [
                          TextButton(
                            onPressed: () => data.loadBootstrap(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    const AttendanceForm(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Students',
                                  value: '$totalStudents',
                                  icon: Icons.people,
                                  color: AppTheme.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatCard(
                                  title: 'Sessions',
                                  value: '$totalSessions',
                                  icon: Icons.event_available,
                                  color: AppTheme.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Years',
                                  value: '${years.length}',
                                  icon: Icons.calendar_today,
                                  color: AppTheme.warning,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatCard(
                                  title: 'Avg Attendance',
                                  value: years.isEmpty
                                      ? '0%'
                                      : '${years.first.averageAttendance.toStringAsFixed(0)}%',
                                  icon: Icons.trending_up,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Text(
                        'Browse by Year',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primary),
                      ),
                    ),
                    if (years.isEmpty && data.loaded)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No sessions yet. Add attendance below to create the first one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    ...years.map((year) => _YearListTile(year: year.year)),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _exportLatestYear(BuildContext context, int year) async {
    final yearData = context.read<DataService>().getYear(year);
    if (yearData == null) return;
    try {
      await PdfService.instance.printYearAttendance(yearData);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }
}

class _YearListTile extends StatelessWidget {
  const _YearListTile({required this.year});

  final int year;

  @override
  Widget build(BuildContext context) {
    final yearData = context.watch<DataService>().getYear(year)!;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.calendar_month, color: AppTheme.primary),
        ),
        title: Text('$year', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Text(
          '${yearData.months.length} months • ${yearData.totalSessions} sessions • ${yearData.averageAttendance.toStringAsFixed(0)}% avg',
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => YearScreen(year: year)));
        },
      ),
    );
  }
}
