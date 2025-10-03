class Timetable {
  final String id;
  final String subject;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String room;
  final bool isActive;
  final String semester;
  final String academicYear;
  final int toleranceMinutes;
  final String timezone;

  Timetable({
    required this.id,
    required this.subject,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.isActive,
    required this.semester,
    required this.academicYear,
    required this.toleranceMinutes,
    required this.timezone,
  });

  factory Timetable.fromJson(Map<String, dynamic> json) {
    print('Parsing timetable JSON: $json');
    try {
      return Timetable(
        id: json['id'] as String,
        subject: json['subject'] as String,
        dayOfWeek: int.parse(json['day_of_week'].toString()),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        room: json['room'] as String,
        isActive: json['is_active'] == 1 || json['is_active'] == true,
        semester: json['semester'] as String? ?? 'Current Semester',
        academicYear: json['academic_year'] as String? ?? DateTime.now().year.toString(),
        toleranceMinutes: int.parse(json['tolerance_minutes']?.toString() ?? '30'),
        timezone: json['timezone'] as String? ?? 'UTC',
      );
    } catch (e) {
      print('Error parsing timetable: $e');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'subject': subject,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'room': room,
      'is_active': isActive,
      'semester': semester,
      'academic_year': academicYear,
      'tolerance_minutes': toleranceMinutes,
      'timezone': timezone,
    };
  }

  String get dayName {
    final days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    return days[dayOfWeek];
  }

} 