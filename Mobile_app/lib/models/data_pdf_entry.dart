class DataPdfEntry {
  const DataPdfEntry({
    required this.id,
    required this.name,
    required this.topics,
    this.description,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final List<String> topics;
  final String? description;
  final bool isCustom;

  DataPdfEntry copyWith({
    String? id,
    String? name,
    List<String>? topics,
    String? description,
    bool? isCustom,
  }) {
    return DataPdfEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      topics: topics ?? this.topics,
      description: description ?? this.description,
      isCustom: isCustom ?? this.isCustom,
    );
  }
}
