class Student {
  const Student({
    required this.id,
    required this.name,
    this.grade,
    this.rollNumber,
    this.phone,
    this.address,
    this.age,
    this.gender,
    this.sanchalanSewa,
    this.stageSewa,
  });

  final String id;
  final String name;
  final String? grade;
  final String? rollNumber;
  final String? phone;
  final String? address;
  final int? age;
  final String? gender;
  final String? sanchalanSewa;
  final String? stageSewa;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      grade: json['grade'] as String?,
      rollNumber: json['rollNumber'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      age: json['age'] is int ? json['age'] as int : int.tryParse('${json['age'] ?? ''}'),
      gender: json['gender'] as String?,
      sanchalanSewa: json['sanchalanSewa'] as String?,
      stageSewa: json['stageSewa'] as String?,
    );
  }

  Student copyWith({
    String? id,
    String? name,
    String? grade,
    String? rollNumber,
    String? phone,
    String? address,
    int? age,
    String? gender,
    String? sanchalanSewa,
    String? stageSewa,
    bool clearGrade = false,
    bool clearPhone = false,
    bool clearAddress = false,
    bool clearAge = false,
  }) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      grade: clearGrade ? null : (grade ?? this.grade),
      rollNumber: rollNumber ?? this.rollNumber,
      phone: clearPhone ? null : (phone ?? this.phone),
      address: clearAddress ? null : (address ?? this.address),
      age: clearAge ? null : (age ?? this.age),
      gender: gender ?? this.gender,
      sanchalanSewa: sanchalanSewa ?? this.sanchalanSewa,
      stageSewa: stageSewa ?? this.stageSewa,
    );
  }
}
