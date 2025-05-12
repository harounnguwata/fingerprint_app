class Student {
  final String id;
  final String userId;
  final String studentId;
  final String fullName;
  final String name;
  final String email;
  final String? fingerprintId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Student({
    required this.id,
    required this.userId,
    required this.studentId,
    required this.fullName,
    required this.name,
    required this.email,
    this.fingerprintId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    return Student(
      id: json['id'],
      userId: json['user_id'],
      studentId: json['student_id'],
      fullName: json['full_name'],
      name: user['name'],
      email: user['email'],
      fingerprintId: json['fingerprint_id'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'student_id': studentId,
      'full_name': fullName,
      'fingerprint_id': fingerprintId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'user': {
        'id': userId,
        'name': name,
        'email': email,
      }
    };
  }
} 