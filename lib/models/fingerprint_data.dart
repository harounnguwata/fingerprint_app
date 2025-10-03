class FingerprintData {
  final String id;
  final String studentId;
  final String fingerprintData;
  final DateTime createdAt;

  FingerprintData({
    required this.id,
    required this.studentId,
    required this.fingerprintData,
    required this.createdAt,
  });

  factory FingerprintData.fromJson(Map<String, dynamic> json) {
    return FingerprintData(
      id: json['id'] ?? '',
      studentId: json['student_id'] ?? '',
      fingerprintData: json['fingerprint_data'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'fingerprint_data': fingerprintData,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class FingerprintResponse {
  final String message;
  final List<FingerprintData> fingerprints;

  FingerprintResponse({
    required this.message,
    required this.fingerprints,
  });

  factory FingerprintResponse.fromJson(Map<String, dynamic> json) {
    return FingerprintResponse(
      message: json['message'] ?? '',
      fingerprints: (json['fingerprints'] as List<dynamic>?)
          ?.map((fingerprint) => FingerprintData.fromJson(fingerprint))
          .toList() ?? [],
    );
  }
}

class FingerprintRegistrationRequest {
  final String studentId;
  final String fingerprintData;

  FingerprintRegistrationRequest({
    required this.studentId,
    required this.fingerprintData,
  });

  Map<String, dynamic> toJson() {
    return {
      'student_id': studentId,
      'fingerprint_data': fingerprintData,
    };
  }
}
