import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.title,
    required this.description,
    required this.category,
    this.durationMinutes,
    this.onEdit,
    this.onDelete,
  });

  final String title;
  final String description;
  final String category;
  final int? durationMinutes;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  IconData _categoryIcon() {
    switch (category.toLowerCase()) {
      case 'Physical Activity':
        return Icons.groups;
      case 'Mental Activity':
        return Icons.school;
      case 'Sewadal':
        return Icons.sports_soccer;
      case 'Volunteers':
        return Icons.volunteer_activism;
      default:
        return Icons.event;
    }
  }

  Color _categoryColor() {
    switch (category.toLowerCase()) {
      case 'Physical Activity':
        return AppTheme.primary;
      case 'Mental Activity':
        return AppTheme.accent;
      case 'Sewadal':
        return AppTheme.success;
      case 'Volunteers':
        return AppTheme.warning;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_categoryIcon(), color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(description, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                  if (durationMinutes != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text('$durationMinutes min', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                      ],
                    ),
                  ],
                  if (onEdit != null || onDelete != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (onEdit != null)
                          TextButton.icon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                        if (onDelete != null)
                          TextButton.icon(
                            onPressed: onDelete,
                            icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.error),
                            label: const Text('Delete', style: TextStyle(color: AppTheme.error)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
