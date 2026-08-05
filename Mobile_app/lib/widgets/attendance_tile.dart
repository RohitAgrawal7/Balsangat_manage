import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../models/attendance_status.dart';
import '../theme/app_theme.dart';

class AttendanceTile extends StatefulWidget {
  const AttendanceTile({
    super.key,
    required this.record,
    this.expanded = false,
    this.onToggle,
    this.onPatch,
    this.onDelete,
    this.onEditInForm,
  });

  final AttendanceRecord record;
  final bool expanded;
  final VoidCallback? onToggle;
  final void Function({
    String? phone,
    String? address,
    String? grade,
    AttendanceStatus? status,
  })? onPatch;
  final VoidCallback? onDelete;
  final VoidCallback? onEditInForm;

  @override
  State<AttendanceTile> createState() => _AttendanceTileState();
}

class _AttendanceTileState extends State<AttendanceTile> {
  late String _phone;
  late String _address;
  late String _grade;
  late AttendanceStatus _status;

  @override
  void initState() {
    super.initState();
    _syncFromRecord();
  }

  @override
  void didUpdateWidget(covariant AttendanceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.student.id != widget.record.student.id ||
        oldWidget.record.status != widget.record.status) {
      _syncFromRecord();
    }
  }

  void _syncFromRecord() {
    _phone = widget.record.student.phone ?? '';
    _address = widget.record.student.address ?? '';
    _grade = widget.record.student.grade ?? '';
    _status = widget.record.status;
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.record.student;
    final statusColor = AppTheme.statusColor(widget.record.status.label);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          ListTile(
            onTap: widget.onToggle,
            leading: CircleAvatar(
              backgroundColor: statusColor.withOpacity(0.15),
              child: Text(
                widget.record.status.shortCode,
                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              [
                if (student.rollNumber != null) 'Roll: ${student.rollNumber}',
                if (student.grade != null) student.grade!,
                if (student.phone != null) student.phone!,
              ].join(' • '),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.record.status.label,
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(widget.expanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
              ],
            ),
          ),
          if (widget.expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(labelText: 'Phone', isDense: true),
                    controller: TextEditingController(text: _phone)
                      ..selection = TextSelection.collapsed(offset: _phone.length),
                    onChanged: (v) {
                      _phone = v;
                      widget.onPatch?.call(phone: v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Address', isDense: true),
                    controller: TextEditingController(text: _address)
                      ..selection = TextSelection.collapsed(offset: _address.length),
                    onChanged: (v) {
                      _address = v;
                      widget.onPatch?.call(address: v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: const InputDecoration(labelText: 'Class', isDense: true),
                    controller: TextEditingController(text: _grade)
                      ..selection = TextSelection.collapsed(offset: _grade.length),
                    onChanged: (v) {
                      _grade = v;
                      widget.onPatch?.call(grade: v);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<AttendanceStatus>(
                    value: _status,
                    decoration: const InputDecoration(labelText: 'Status', isDense: true),
                    items: AttendanceStatus.values
                        .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _status = v);
                      widget.onPatch?.call(status: v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (widget.onEditInForm != null)
                        TextButton.icon(
                          onPressed: widget.onEditInForm,
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Edit in Form'),
                        ),
                      const Spacer(),
                      if (widget.onDelete != null)
                        TextButton.icon(
                          onPressed: widget.onDelete,
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.error),
                          label: const Text('Delete', style: TextStyle(color: AppTheme.error)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
