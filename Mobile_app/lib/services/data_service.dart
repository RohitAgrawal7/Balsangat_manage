import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/attendance_status.dart';
import '../models/edit_target.dart';
import '../models/month_data.dart';
import '../models/student.dart';
import '../models/sunday_session.dart';
import '../models/year_data.dart';
import '../utils/sunday_helpers.dart';
import 'api_client.dart';
import 'auth_service.dart';

class AttendanceActionResult {
  const AttendanceActionResult({
    required this.year,
    required this.month,
    required this.dateKey,
    required this.weekNumber,
    required this.studentName,
    required this.isUpdate,
  });

  final int year;
  final int month;
  final String dateKey;
  final int weekNumber;
  final String studentName;
  final bool isUpdate;
}

class DataService extends ChangeNotifier {
  DataService._();
  static final DataService instance = DataService._();

  List<Student> _students = [];
  List<YearData> _years = [];
  EditTarget? editTarget;
  bool loading = false;
  bool loaded = false;
  String? loadError;

  List<Student> get students => List.unmodifiable(_students);
  List<YearData> get years => List.unmodifiable(_years);

  YearData? getYear(int year) {
    try {
      return _years.firstWhere((y) => y.year == year);
    } catch (_) {
      return null;
    }
  }

  MonthData? getMonth(int year, int month) {
    final yearData = getYear(year);
    if (yearData == null) return null;
    try {
      return yearData.months.firstWhere((m) => m.month == month);
    } catch (_) {
      return null;
    }
  }

  SundaySession? getSunday(int year, int month, int weekNumber) {
    final monthData = getMonth(year, month);
    if (monthData == null) return null;
    try {
      return monthData.sundays.firstWhere((s) => s.weekNumber == weekNumber);
    } catch (_) {
      return null;
    }
  }

  SundaySession? getSessionByDate(int year, int month, DateTime date) {
    final monthData = getMonth(year, month);
    if (monthData == null) return null;
    try {
      return monthData.sundays.firstWhere((s) => sameDay(s.date, date));
    } catch (_) {
      return null;
    }
  }

  void setEditTarget(EditTarget? target) {
    editTarget = target;
    notifyListeners();
  }

  void clearLocal() {
    _students = [];
    _years = [];
    editTarget = null;
    loaded = false;
    loadError = null;
    loading = false;
    notifyListeners();
  }

  Future<void> loadBootstrap({bool silent = false}) async {
    if (!silent) {
      loading = true;
      loadError = null;
      notifyListeners();
    }

    try {
      final data = await ApiClient.instance.getBootstrap();
      _students = (data['students'] as List? ?? [])
          .map((e) => Student.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _years = (data['years'] as List? ?? [])
          .map((e) => YearData.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      loaded = true;
      loadError = null;
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        await AuthService.instance.handleUnauthorized();
      }
      loadError = e is ApiException ? e.message : e.toString();
      if (!loaded) {
        _students = [];
        _years = [];
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshAfterMutation() async {
    await loadBootstrap(silent: true);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        await AuthService.instance.handleUnauthorized();
      }
      rethrow;
    }
  }

  Future<AttendanceActionResult> saveAttendance({
    String? studentId,
    required String name,
    String? phone,
    String? address,
    int? age,
    String? grade,
    AttendanceStatus status = AttendanceStatus.present,
    String? topic,
    required DateTime date,
  }) {
    return _guard(() async {
      final result = await ApiClient.instance.saveAttendance({
        if (studentId != null) 'studentId': studentId,
        'name': name.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
        if (age != null) 'age': age,
        if (grade != null && grade.trim().isNotEmpty) 'grade': grade.trim(),
        'status': status.name,
        if (topic != null && topic.trim().isNotEmpty) 'topic': topic.trim(),
        'date': toDateKey(date),
      });
      await _refreshAfterMutation();
      return AttendanceActionResult(
        year: result['year'] as int,
        month: result['month'] as int,
        dateKey: result['dateKey'] as String,
        weekNumber: result['weekNumber'] as int,
        studentName: result['studentName'] as String? ?? name.trim(),
        isUpdate: result['isUpdate'] as bool? ?? false,
      );
    });
  }

  Future<void> patchAttendance({
    required String studentId,
    required int year,
    required int month,
    required DateTime date,
    String? name,
    String? phone,
    String? address,
    String? grade,
    int? age,
    AttendanceStatus? status,
    bool clearPhone = false,
    bool clearAddress = false,
    bool clearGrade = false,
    bool clearAge = false,
  }) {
    return _guard(() async {
      final patch = <String, dynamic>{};
      if (name != null && name.trim().isNotEmpty) patch['name'] = name.trim();
      if (phone != null || clearPhone) patch['phone'] = clearPhone ? null : phone?.trim();
      if (address != null || clearAddress) {
        patch['address'] = clearAddress ? null : address?.trim();
      }
      if (grade != null || clearGrade) patch['grade'] = clearGrade ? null : grade?.trim();
      if (age != null || clearAge) patch['age'] = clearAge ? null : age;
      if (status != null) patch['status'] = status.name;
      if (patch.isEmpty) return;

      await ApiClient.instance.patchAttendance(toDateKey(date), studentId, patch);
      await _refreshAfterMutation();
    });
  }

  Future<bool> deleteAttendance({
    required String studentId,
    required int year,
    required int month,
    required DateTime date,
  }) {
    return _guard(() async {
      await ApiClient.instance.deleteAttendance(toDateKey(date), studentId);
      editTarget = null;
      await _refreshAfterMutation();
      return true;
    });
  }

  Future<void> updateSessionTopic({
    required int year,
    required int month,
    required DateTime date,
    required String topic,
  }) {
    return _guard(() async {
      await ApiClient.instance.updateSessionTopic(toDateKey(date), topic.trim());
      await _refreshAfterMutation();
    });
  }

  Future<void> saveActivity({
    String? id,
    required String title,
    required String description,
    required String category,
    int? durationMinutes,
    required int year,
    required int month,
    required DateTime date,
  }) {
    return _guard(() async {
      await ApiClient.instance.saveActivity(toDateKey(date), {
        if (id != null) 'id': id,
        'title': title.trim(),
        'description': description.trim(),
        'category': category.trim(),
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
      });
      await _refreshAfterMutation();
    });
  }

  Future<void> deleteActivity({
    required String activityId,
    required int year,
    required int month,
    required DateTime date,
  }) {
    return _guard(() async {
      await ApiClient.instance.deleteActivity(toDateKey(date), activityId);
      await _refreshAfterMutation();
    });
  }

  String monthName(int month) => DateFormat('MMMM').format(DateTime(2024, month));
  String formatDate(DateTime date) => DateFormat('dd MMM yyyy').format(date);
  String formatDay(DateTime date) => DateFormat('EEEE').format(date);
}
