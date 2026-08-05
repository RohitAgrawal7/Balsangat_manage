import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/attendance_status.dart';
import '../../models/student.dart';
import '../../services/data_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/sunday_helpers.dart';
import 'date_calendar.dart';
import 'student_name_field.dart';

const _gradeOptions = [
  '',
  'Grade 1',
  'Grade 2',
  'Grade 3',
  'Grade 4',
  'Grade 5',
  'Grade 6',
  'Grade 7',
  'Grade 8',
  'Grade 9',
  'Grade 10',
  'Grade 11',
  'Grade 12',
];

class AttendanceForm extends StatefulWidget {
  const AttendanceForm({super.key});

  @override
  State<AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends State<AttendanceForm> {
  DateTime _selectedDate = DateTime.now();
  String _topic = '';
  String? _studentId;
  String _name = '';
  String _phone = '';
  String _address = '';
  String _age = '';
  String _grade = '';
  AttendanceStatus _status = AttendanceStatus.present;
  String? _error;
  String? _successName;
  bool _topicHydrating = true;
  Timer? _topicTimer;
  Timer? _liveTimer;
  bool _hydrating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTopic());
  }

  void _loadTopic() {
    final data = context.read<DataService>();
    final session = data.getSessionByDate(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate,
    );
    setState(() {
      _topic = session?.topic ?? '';
      _topicHydrating = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final target = context.watch<DataService>().editTarget;
    if (target != null) {
      _hydrating = true;
      final data = context.read<DataService>();
      final session = data.getSessionByDate(target.year, target.month, target.date);
      final record = session?.attendance.where((a) => a.student.id == target.studentId).firstOrNull;
      if (record != null) {
        setState(() {
          _selectedDate = DateTime(target.date.year, target.date.month, target.date.day);
          _studentId = record.student.id;
          _name = record.student.name;
          _phone = record.student.phone ?? '';
          _address = record.student.address ?? '';
          _age = record.student.age?.toString() ?? '';
          _grade = record.student.grade ?? '';
          _status = record.status;
          _topic = session?.topic ?? '';
        });
      }
      Future.delayed(const Duration(milliseconds: 50), () => _hydrating = false);
    }
  }

  bool _isInSession(DataService data) =>
      _studentId != null && data.getSessionByDate(_selectedDate.year, _selectedDate.month, _selectedDate)?.attendance.any((a) => a.student.id == _studentId) == true;

  void _onTopicChanged(String value) {
    setState(() => _topic = value);
    if (_topicHydrating) return;
    _topicTimer?.cancel();
    _topicTimer = Timer(const Duration(milliseconds: 400), () {
      context.read<DataService>().updateSessionTopic(
            year: _selectedDate.year,
            month: _selectedDate.month,
            date: _selectedDate,
            topic: _topic,
          ).catchError((_) {});
    });
  }

  void _onDateChanged(DateTime date) {
    setState(() {
      _selectedDate = date;
      _topicHydrating = true;
    });
    final session = context.read<DataService>().getSessionByDate(date.year, date.month, date);
    setState(() {
      _topic = session?.topic ?? '';
      _topicHydrating = false;
    });
  }

  void _applyStudent(Student student) {
    _hydrating = true;
    final data = context.read<DataService>();
    final session = data.getSessionByDate(_selectedDate.year, _selectedDate.month, _selectedDate);
    final record = session?.attendance.where((a) => a.student.id == student.id).firstOrNull;
    final fields = studentToFormFields(student, status: record?.status.name ?? 'present');
    setState(() {
      _studentId = fields['studentId'] as String;
      _name = fields['name'] as String;
      _phone = fields['phone'] as String;
      _address = fields['address'] as String;
      _age = fields['age'] as String;
      _grade = fields['grade'] as String;
      _status = AttendanceStatus.values.byName(fields['status'] as String);
    });
    Future.delayed(const Duration(milliseconds: 50), () => _hydrating = false);
  }

  void _clearStudentFields() {
    setState(() {
      _studentId = null;
      _phone = '';
      _address = '';
      _age = '';
      _grade = '';
      _status = AttendanceStatus.present;
    });
  }

  void _scheduleLivePatch() {
    if (_hydrating || _studentId == null) return;
    final data = context.read<DataService>();
    if (!_isInSession(data)) return;

    _liveTimer?.cancel();
    _liveTimer = Timer(const Duration(milliseconds: 350), () {
      data
          .patchAttendance(
            studentId: _studentId!,
            year: _selectedDate.year,
            month: _selectedDate.month,
            date: _selectedDate,
            phone: _phone,
            address: _address,
            grade: _grade,
            status: _status,
          )
          .catchError((_) {});
    });
  }

  Future<void> _submit() async {
    if (_name.trim().isEmpty) {
      setState(() => _error = 'Student name is required');
      return;
    }

    int? age;
    if (_age.trim().isNotEmpty) {
      age = int.tryParse(_age);
      if (age == null || age < 1 || age > 100) {
        setState(() => _error = 'Please enter a valid age');
        return;
      }
    }

    try {
      final result = await context.read<DataService>().saveAttendance(
            studentId: _studentId,
            name: _name,
            phone: _phone.isEmpty ? null : _phone,
            address: _address.isEmpty ? null : _address,
            age: age,
            grade: _grade.isEmpty ? null : _grade,
            status: _status,
            topic: _topic.isEmpty ? null : _topic,
            date: _selectedDate,
          );

      if (!mounted) return;
      setState(() {
        _error = null;
        _successName = result.studentName;
        _studentId = null;
        _name = '';
        _phone = '';
        _address = '';
        _age = '';
        _grade = '';
        _status = AttendanceStatus.present;
      });
      context.read<DataService>().setEditTarget(null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _topicTimer?.cancel();
    _liveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();
    final isEditing = _isInSession(data);
    final profileLoaded = _studentId != null;
    final filledBorder = profileLoaded
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppTheme.success.withOpacity(0.3)),
          )
        : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [AppTheme.primary, AppTheme.primaryLight]),
            ),
            child: Row(
              children: [
                Icon(isEditing ? Icons.edit : Icons.person_add, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? 'Edit Attendance' : 'Add Attendance',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      Text(
                        'Type a name to auto-fill existing student details',
                        style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Select Date', style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primary)),
                const SizedBox(height: 8),
                DateCalendar(selected: _selectedDate, onSelect: _onDateChanged),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Recording for: ${data.monthName(_selectedDate.month)} ${_selectedDate.year} → ${sessionLabel(_selectedDate)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Session Topic (optional)',
                    prefixIcon: Icon(Icons.menu_book_outlined, size: 20),
                  ),
                  controller: TextEditingController(text: _topic)
                    ..selection = TextSelection.collapsed(offset: _topic.length),
                  onChanged: _onTopicChanged,
                ),
                const Divider(height: 28),
                StudentNameField(
                  students: data.students,
                  value: _name,
                  studentId: _studentId,
                  onChanged: (v) => setState(() {
                    _name = v;
                    _studentId = null;
                  }),
                  onSelectStudent: _applyStudent,
                  onClearStudent: _clearStudentFields,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'Phone (optional)',
                          enabledBorder: filledBorder,
                        ),
                        controller: TextEditingController(text: _phone)
                          ..selection = TextSelection.collapsed(offset: _phone.length),
                        onChanged: (v) {
                          setState(() => _phone = v);
                          _scheduleLivePatch();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          labelText: 'Age (optional)',
                          enabledBorder: filledBorder,
                        ),
                        keyboardType: TextInputType.number,
                        controller: TextEditingController(text: _age)
                          ..selection = TextSelection.collapsed(offset: _age.length),
                        onChanged: (v) => setState(() => _age = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'Address (optional)',
                    enabledBorder: filledBorder,
                  ),
                  controller: TextEditingController(text: _address)
                    ..selection = TextSelection.collapsed(offset: _address.length),
                  onChanged: (v) {
                    setState(() => _address = v);
                    _scheduleLivePatch();
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _grade.isEmpty ? '' : _grade,
                        decoration: InputDecoration(
                          labelText: 'Class (optional)',
                          enabledBorder: filledBorder,
                        ),
                        items: _gradeOptions
                            .map((g) => DropdownMenuItem(value: g, child: Text(g.isEmpty ? 'Select class' : g)))
                            .toList(),
                        onChanged: (v) {
                          setState(() => _grade = v ?? '');
                          _scheduleLivePatch();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<AttendanceStatus>(
                        value: _status,
                        decoration: InputDecoration(
                          labelText: 'Status',
                          enabledBorder: filledBorder,
                        ),
                        items: AttendanceStatus.values
                            .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _status = v);
                          _scheduleLivePatch();
                        },
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppTheme.error)),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isEditing
                        ? 'Save Changes'
                        : _studentId != null
                            ? 'Save ${_name.split(' ').first} → ${sessionLabel(_selectedDate)}'
                            : 'Save New Student → ${sessionLabel(_selectedDate)}',
                  ),
                ),
                if (_successName != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppTheme.success, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Saved $_successName successfully')),
                        TextButton(
                          onPressed: () => setState(() => _successName = null),
                          child: const Text('Dismiss'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
