import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/student.dart';
import '../../theme/app_theme.dart';

class StudentNameField extends StatefulWidget {
  const StudentNameField({
    super.key,
    required this.students,
    required this.value,
    this.studentId,
    required this.onChanged,
    required this.onSelectStudent,
    required this.onClearStudent,
  });

  final List<Student> students;
  final String value;
  final String? studentId;
  final ValueChanged<String> onChanged;
  final ValueChanged<Student> onSelectStudent;
  final VoidCallback onClearStudent;

  @override
  State<StudentNameField> createState() => _StudentNameFieldState();
}

class _StudentNameFieldState extends State<StudentNameField> {
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _autoFillTimer;

  @override
  void dispose() {
    _removeOverlay();
    _focusNode.dispose();
    _autoFillTimer?.cancel();
    super.dispose();
  }

  List<Student> get _suggestions {
    final query = widget.value.trim().toLowerCase();
    if (query.isEmpty) return widget.students.take(6).toList();
    final list = widget.students.where((s) => s.name.toLowerCase().contains(query)).toList();
    list.sort((a, b) {
      final aStart = a.name.toLowerCase().startsWith(query) ? 0 : 1;
      final bStart = b.name.toLowerCase().startsWith(query) ? 0 : 1;
      if (aStart != bStart) return aStart.compareTo(bStart);
      return a.name.compareTo(b.name);
    });
    return list.take(6).toList();
  }

  Student? get _matchedStudent {
    final query = widget.value.trim();
    if (query.isEmpty) return null;
    for (final s in widget.students) {
      if (s.name.toLowerCase() == query.toLowerCase()) return s;
    }
    return null;
  }

  bool get _profileLoaded =>
      widget.studentId != null && _matchedStudent?.id == widget.studentId;

  bool get _isNewStudent => widget.value.trim().isNotEmpty && _matchedStudent == null;

  void _showOverlay() {
    _removeOverlay();
    final suggestions = _suggestions;
    if (suggestions.isEmpty || !_focusNode.hasFocus) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: MediaQuery.of(context).size.width - 64,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 52),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: suggestions.length,
              itemBuilder: (context, index) {
                final student = suggestions[index];
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primary.withOpacity(0.1),
                    child: Text(
                      student.name[0].toUpperCase(),
                      style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    [
                      if (student.grade != null) student.grade!,
                      if (student.phone != null) student.phone!,
                    ].join(' • '),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  onTap: () {
                    widget.onSelectStudent(student);
                    _removeOverlay();
                    _focusNode.unfocus();
                  },
                );
              },
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _handleChanged(String value) {
    widget.onChanged(value);
    if (widget.studentId != null) {
      final selected = widget.students.where((s) => s.id == widget.studentId).firstOrNull;
      if (selected == null || selected.name.toLowerCase() != value.trim().toLowerCase()) {
        widget.onClearStudent();
      }
    }

    _autoFillTimer?.cancel();
    if (value.trim().isNotEmpty) {
      _autoFillTimer = Timer(const Duration(milliseconds: 450), () {
        final exact = _matchedStudent;
        if (exact != null) widget.onSelectStudent(exact);
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _showOverlay());
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Saints Name *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              if (_profileLoaded)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, size: 12, color: AppTheme.success),
                      SizedBox(width: 4),
                      Text('Profile loaded', style: TextStyle(fontSize: 10, color: AppTheme.success, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              if (_isNewStudent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.person_add, size: 12, color: AppTheme.accent),
                      SizedBox(width: 4),
                      Text('New student', style: TextStyle(fontSize: 10, color: AppTheme.accent, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            focusNode: _focusNode,
            controller: TextEditingController(text: widget.value)
              ..selection = TextSelection.collapsed(offset: widget.value.length),
            onChanged: _handleChanged,
            onTap: () => WidgetsBinding.instance.addPostFrameCallback((_) => _showOverlay()),
            onEditingComplete: _removeOverlay,
            decoration: InputDecoration(
              hintText: 'Type name e.g. Aarav...',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: _profileLoaded ? AppTheme.success.withOpacity(0.05) : Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: _profileLoaded ? AppTheme.success.withOpacity(0.4) : Colors.grey.shade300,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Start typing — matching students auto-fill details',
            style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

Map<String, dynamic> studentToFormFields(Student student, {String status = 'present'}) {
  return {
    'studentId': student.id,
    'name': student.name,
    'phone': student.phone ?? '',
    'address': student.address ?? '',
    'age': student.age?.toString() ?? '',
    'grade': student.grade ?? '',
    'status': status,
  };
}
