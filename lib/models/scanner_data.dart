class ScannerStats {
  final int totalScansToday;
  final CurrentClass? currentClass;
  final LastScan? lastScan;

  ScannerStats({
    required this.totalScansToday,
    this.currentClass,
    this.lastScan,
  });

  factory ScannerStats.fromJson(Map<String, dynamic> json) {
    return ScannerStats(
      totalScansToday: json['total_scans_today'] ?? 0,
      currentClass: json['current_class'] != null
          ? CurrentClass.fromJson(json['current_class'])
          : null,
      lastScan: json['last_scan'] != null
          ? LastScan.fromJson(json['last_scan'])
          : null,
    );
  }
}

class CurrentClass {
  final String id;
  final String subject;
  final String subjectCode;
  final String startTime;
  final String endTime;
  final int totalStudents;
  final int presentStudents;

  CurrentClass({
    required this.id,
    required this.subject,
    required this.subjectCode,
    required this.startTime,
    required this.endTime,
    required this.totalStudents,
    required this.presentStudents,
  });

  factory CurrentClass.fromJson(Map<String, dynamic> json) {
    return CurrentClass(
      id: json['id'] ?? '',
      subject: json['subject'] ?? '',
      subjectCode: json['subject_code'] ?? '',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      totalStudents: json['total_students'] ?? 0,
      presentStudents: json['present_students'] ?? 0,
    );
  }

  double get attendanceRate {
    if (totalStudents == 0) return 0.0;
    return (presentStudents / totalStudents) * 100;
  }
}

class LastScan {
  final String studentName;
  final String studentId;
  final DateTime timestamp;

  LastScan({
    required this.studentName,
    required this.studentId,
    required this.timestamp,
  });

  factory LastScan.fromJson(Map<String, dynamic> json) {
    return LastScan(
      studentName: json['student_name'] ?? '',
      studentId: json['student_id'] ?? '',
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class AttendanceRecord {
  final String id;
  final String studentName;
  final String studentId;
  final DateTime? timeIn;
  final String status;

  AttendanceRecord({
    required this.id,
    required this.studentName,
    required this.studentId,
    this.timeIn,
    required this.status,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] ?? '',
      studentName: json['student_name'] ?? '',
      studentId: json['student_id'] ?? '',
      timeIn: json['time_in'] != null ? DateTime.parse(json['time_in']) : null,
      status: json['status'] ?? 'absent',
    );
  }

  bool get isPresent => status == 'present';
  bool get isAbsent => status == 'absent';
  bool get isLate => status == 'late';
}
