class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.durationMinutes,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final int? durationMinutes;

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      durationMinutes: json['durationMinutes'] is int
          ? json['durationMinutes'] as int
          : int.tryParse('${json['durationMinutes'] ?? ''}'),
    );
  }

  Activity copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    int? durationMinutes,
  }) {
    return Activity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}
