class Attendance {
  final String id;
  final String studentId;
  final String timetableId;
  final DateTime date;
  final String timeIn;
  final bool isApproved;
  final String timezone;

  Attendance({
    required this.id,
    required this.studentId,
    required this.timetableId,
    required this.date,
    required this.timeIn,
    required this.isApproved,
    required this.timezone,
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      id: json['id'],
      studentId: json['student_id'],
      timetableId: json['timetable_id'],
      date: DateTime.parse(json['date']),
      timeIn: json['time_in'],
      isApproved: json['is_approved'] == 1 || json['is_approved'] == true,
      timezone: json['timezone'] ?? DateTime.now().timeZoneName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'timetable_id': timetableId,
      'date': date.toIso8601String(),
      'time_in': timeIn,
      'is_approved': isApproved,
      'timezone': timezone,
    };
  }
} 