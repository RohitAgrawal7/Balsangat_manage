import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/data_service.dart';
import '../../theme/app_theme.dart';

class SessionTopicField extends StatefulWidget {
  const SessionTopicField({
    super.key,
    required this.year,
    required this.month,
    required this.date,
    required this.initialTopic,
    this.compact = false,
  });

  final int year;
  final int month;
  final DateTime date;
  final String? initialTopic;
  final bool compact;

  @override
  State<SessionTopicField> createState() => _SessionTopicFieldState();
}

class _SessionTopicFieldState extends State<SessionTopicField> {
  late String _value;
  bool _hydrating = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _value = widget.initialTopic ?? '';
    Future.delayed(const Duration(milliseconds: 50), () => _hydrating = false);
  }

  @override
  void didUpdateWidget(covariant SessionTopicField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTopic != widget.initialTopic) {
      _hydrating = true;
      _value = widget.initialTopic ?? '';
      Future.delayed(const Duration(milliseconds: 50), () => _hydrating = false);
    }
  }

  void _onChanged(String value) {
    setState(() => _value = value);
    if (_hydrating) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), () {
      context
          .read<DataService>()
          .updateSessionTopic(
            year: widget.year,
            month: widget.month,
            date: widget.date,
            topic: _value,
          )
          .catchError((_) {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      decoration: InputDecoration(
        labelText: 'Topic',
        hintText: 'Add session topic...',
        isDense: widget.compact,
        prefixIcon: const Icon(Icons.menu_book_outlined, size: 18),
        suffixIcon: const Icon(Icons.edit, size: 16),
        filled: true,
        fillColor: widget.compact ? Colors.grey.shade50 : Colors.white.withOpacity(0.1),
        labelStyle: widget.compact ? null : const TextStyle(color: Colors.white70),
        enabledBorder: widget.compact
            ? OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300))
            : OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.white.withOpacity(0.3))),
      ),
      style: widget.compact ? const TextStyle(color: AppTheme.accent, fontSize: 13) : const TextStyle(color: Colors.white),
      controller: TextEditingController(text: _value)..selection = TextSelection.collapsed(offset: _value.length),
      onChanged: _onChanged,
      onTapOutside: (_) {},
    );
  }
}
