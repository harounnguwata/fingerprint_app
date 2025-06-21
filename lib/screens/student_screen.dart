import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/api_service.dart';
import 'dart:math';
import 'dart:async';

// Main Screen Widget
class StudentScreen extends StatefulWidget {
  const StudentScreen({Key? key}) : super(key: key);

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  int _selectedIndex = 0;
  Map<String, dynamic>? userData;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, dynamic> && userData == null) {
      setState(() {
        userData = args;
      });
    }
  }

  Future<void> _logout() async {
    try {
      await ApiService.staffLogout(); // Assuming same logout endpoint
    } catch (e) {
      // Handle error, maybe show a snackbar
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    if (userData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final studentName = userData?['student']?['full_name'] ??
        userData?['user']?['name'] ??
        'Student';
    final studentEmail = userData?['user']?['email'] ?? 'No email';
    final studentId = userData?['student']?['id'];

    final List<Widget> pages = [
      StudentDashboardTab(studentId: studentId),
      StudentStatusTab(studentId: studentId),
      StudentStatsTab(studentId: studentId),
    ];

    final List<String> titles = [
      "Hi, $studentName",
      "Attendance Status",
      "My Stats"
    ];

    return Scaffold(
      backgroundColor: Colors.blue[800],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(titles[_selectedIndex],
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
                style: TextStyle(
                    color: Colors.blue[800], fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(studentName),
              accountEmail: Text(studentEmail),
              currentAccountPicture: CircleAvatar(
                child: Text(studentName.isNotEmpty
                    ? studentName[0].toUpperCase()
                    : 'S'),
              ),
              decoration: BoxDecoration(color: Colors.blue[800]),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: _logout,
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30.0),
            topRight: Radius.circular(30.0),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30.0),
            topRight: Radius.circular(30.0),
          ),
          child: IndexedStack(index: _selectedIndex, children: pages),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: Colors.blue[800],
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Dashboard'),
          BottomNavigationBarItem(
              icon: Icon(Icons.check_circle_outline), label: 'Status'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
        ],
      ),
    );
  }
}

// Dashboard Tab with Calendar
class StudentDashboardTab extends StatefulWidget {
  final String? studentId;
  const StudentDashboardTab({Key? key, this.studentId}) : super(key: key);

  @override
  _StudentDashboardTabState createState() => _StudentDashboardTabState();
}

class _StudentDashboardTabState extends State<StudentDashboardTab> {
  Map<DateTime, List<dynamic>> _events = {};
  List<dynamic> _selectedEvents = [];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isLoading = true;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchData();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      _currentPosition = await Geolocator.getCurrentPosition();
      setState(() {});
    } catch (e) {
      // ignore location error
    }
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.getWeekTimetable();
      if (!mounted) return;

      final events = <DateTime, List<dynamic>>{};
      // Get the current week's Sunday
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday % 7));
      final days = [
        'sunday',
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'friday',
        'saturday'
      ];

      for (int i = 0; i < days.length; i++) {
        final dayName = days[i];
        final date = startOfWeek.add(Duration(days: i));
        final classList = response[dayName] ?? [];
        if (classList.isNotEmpty) {
          events[DateTime(date.year, date.month, date.day)] =
              List.from(classList);
        }
      }

      setState(() {
        _events = events;
        _selectedEvents = _getEventsForDay(_selectedDay!);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> _getEventsForDay(DateTime day) {
    return _events[DateTime(day.year, day.month, day.day)] ?? [];
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  bool _canSign(DateTime startTime) {
    final now = DateTime.now().toUtc();
    return now.isAfter(startTime) &&
        now.isBefore(startTime.add(const Duration(minutes: 30)));
  }

  Future<bool> _authenticateWithFingerprint() async {
    final localAuth = LocalAuthentication();
    return await localAuth.authenticate(
      localizedReason: 'Authenticate to sign attendance',
      options: const AuthenticationOptions(biometricOnly: true),
    );
  }

  Future<void> _signAttendance(Map<String, dynamic> classData) async {
    try {
      DateTime? startTime;
      try {
        final startTimeStr = classData['startTime'];
        if (startTimeStr != null && startTimeStr.isNotEmpty) {
          startTime = DateTime.parse(startTimeStr);
        } else {
          _showDialog('Class start time is missing. Please contact admin.');
          return;
        }
      } catch (_) {
        _showDialog('Invalid class start time format. Please contact admin.');
        return;
      }
      final now = DateTime.now().toUtc();
      if (now.isBefore(startTime)) {
        _showDialog('You cannot sign attendance before the class starts.');
        return;
      }
      if (!_canSign(startTime)) {
        _showDialog('You can only sign within 30 minutes after class starts.');
        return;
      }
      if (_currentPosition == null) {
        await _getCurrentLocation();
        if (_currentPosition == null) {
          _showDialog('Could not get your location.');
          return;
        }
      }
      final classLat = classData['latitude'] ?? classData['latitude:'];
      final classLon = classData['longitude'] ?? classData['longitude:'];
      final distance = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        classLat is String ? double.parse(classLat) : classLat,
        classLon is String ? double.parse(classLon) : classLon,
      );
      const double allowedSignDistanceMeters = 100;
      if (distance > allowedSignDistanceMeters) {
        _showDialog('You are too far from the venue to sign.');
        return;
      }
      final authenticated = await _authenticateWithFingerprint();
      if (!authenticated) {
        _showDialog('Fingerprint authentication failed.');
        return;
      }
      await ApiService.signAttendance(classData['id'], widget.studentId!);
      _showDialog('Attendance signed successfully!', success: true);
    } catch (e) {
      _showDialog('Failed to sign attendance: $e');
    }
  }

  void _showDialog(String message, {bool success = false}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(success ? 'Success' : 'Warning'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (success) _fetchData();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildClassCard(Map<String, dynamic> classData) {
    final startTimeStr = classData['startTime'];
    final endTimeStr = classData['endTime'];
    DateTime? startTime;
    DateTime? endTime;
    try {
      if (startTimeStr != null && startTimeStr.isNotEmpty) {
        startTime = DateTime.parse(startTimeStr);
      }
      if (endTimeStr != null && endTimeStr.isNotEmpty) {
        endTime = DateTime.parse(endTimeStr);
      }
    } catch (_) {
      // fallback: ignore parsing error
    }
    final now = DateTime.now();
    String timeInfo = '';
    if (startTime != null && endTime != null) {
      if (now.isBefore(startTime)) {
        final diff = startTime.difference(now);
        timeInfo = 'Starts in ${diff.inMinutes} min';
      } else if (now.isAfter(startTime) && now.isBefore(endTime)) {
        final diff = endTime.difference(now);
        timeInfo = 'Ends in ${diff.inMinutes} min';
      } else if (now.isAfter(endTime)) {
        timeInfo = 'Class ended';
      }
    }
    double? distance;
    if (_currentPosition != null &&
        classData['latitude'] != null &&
        classData['longitude'] != null) {
      final classLat = classData['latitude'] ?? classData['latitude:'];
      final classLon = classData['longitude'] ?? classData['longitude:'];
      distance = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        classLat is String ? double.parse(classLat) : classLat,
        classLon is String ? double.parse(classLon) : classLon,
      );
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    classData['title'] ?? classData['subject'] ?? 'No Title',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    startTime != null && endTime != null
                        ? '${DateFormat.Hm().format(startTime)} - ${DateFormat.Hm().format(endTime)}'
                        : (classData['time'] ?? ''),
                    style: TextStyle(
                        color: Colors.blue[800], fontWeight: FontWeight.bold),
                  ),
                )
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
                Icons.location_on, 'Room: ${classData['location'] ?? 'N/A'}'),
            _buildInfoRow(Icons.person,
                'Instructor: ${classData['instructor'] ?? 'N/A'}'),
            if (distance != null)
              _buildInfoRow(Icons.social_distance,
                  'Distance: ${distance.toStringAsFixed(1)} meters'),
            if (timeInfo.isNotEmpty) _buildInfoRow(Icons.access_time, timeInfo),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _signAttendance(classData),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.fingerprint),
                label: const Text('Sign Attendance'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black54),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildCalendar(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Divider(thickness: 1.5),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        "Classes for " +
                            (_selectedDay != null
                                ? DateFormat.yMMMd().format(_selectedDay!)
                                : ''),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
              ),
              Expanded(
                child: _selectedEvents.isNotEmpty
                    ? ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _selectedEvents.length,
                        itemBuilder: (context, index) {
                          final event = _selectedEvents[index];
                          return _buildClassCard(event);
                        },
                      )
                    : const Center(child: Text("No classes for this day.")),
              ),
            ],
          );
  }

  Widget _buildCalendar() {
    return TableCalendar(
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: _focusedDay,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      onDaySelected: (selectedDay, focusedDay) {
        if (!isSameDay(_selectedDay, selectedDay)) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
            _selectedEvents = _getEventsForDay(selectedDay);
          });
        }
      },
      eventLoader: _getEventsForDay,
      calendarStyle: CalendarStyle(
        todayDecoration: BoxDecoration(
          color: Colors.blue[200],
          shape: BoxShape.circle,
        ),
        selectedDecoration: BoxDecoration(
          color: Colors.blue[800],
          shape: BoxShape.circle,
        ),
        markerDecoration: BoxDecoration(
          color: Colors.red[400],
          shape: BoxShape.circle,
        ),
      ),
      headerStyle: const HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
      ),
    );
  }
}

// Redesigned Status Tab
class StudentStatusTab extends StatefulWidget {
  final String? studentId;
  const StudentStatusTab({Key? key, required this.studentId}) : super(key: key);

  @override
  State<StudentStatusTab> createState() => _StudentStatusTabState();
}

class _StudentStatusTabState extends State<StudentStatusTab> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _attendance = [];

  @override
  void initState() {
    super.initState();
    if (widget.studentId != null) {
      _fetchAttendance();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = "Student ID not found.";
      });
    }
  }

  Future<void> _fetchAttendance() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final attendance =
          await ApiService.getStudentAttendance(widget.studentId!);
      setState(() {
        _attendance = attendance;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!));
    }
    if (_attendance.isEmpty) {
      return const Center(child: Text('No attendance records found.'));
    }
    return Container(
      color: const Color(0xFFF5F6FA),
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: _attendance.length,
        itemBuilder: (context, index) {
          final record = _attendance[index];
          final isLate = record['status'] != 'on_time';
          final statusColor = isLate ? Colors.orangeAccent : Colors.green;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 3,
            shadowColor: Colors.black.withOpacity(0.1),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                      isLate ? Icons.warning_amber_rounded : Icons.check_circle,
                      color: statusColor,
                      size: 30),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(record['subject'] ?? 'No Subject',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('Date: ${record['date']}',
                            style: const TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(isLate ? 'Late' : 'On Time',
                          style: TextStyle(
                              color: statusColor, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(DateFormat.jm()
                          .format(DateTime.parse(record['time_in']))),
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// Redesigned Stats Tab
class StudentStatsTab extends StatefulWidget {
  final String? studentId;
  const StudentStatsTab({Key? key, required this.studentId}) : super(key: key);

  @override
  _StudentStatsTabState createState() => _StudentStatsTabState();
}

class _StudentStatsTabState extends State<StudentStatsTab> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    if (widget.studentId != null) {
      _fetchStats();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = "Student ID not found.";
      });
    }
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final stats = await ApiService.getStudentStats(widget.studentId!);
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!));
    }
    if (_stats == null) {
      return const Center(child: Text('No stats available.'));
    }

    final overallStats = _stats!['overall_stats'];
    final classDetails = _stats!['class_details'] as List;

    return Container(
      color: const Color(0xFFF5F6FA),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildOverallStatsCard(_stats!['overall_stats']),
          const SizedBox(height: 24),
          const Text("Class Details",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...classDetails.map((detail) => _buildClassStatCard(detail)),
        ],
      ),
    );
  }

  Widget _buildOverallStatsCard(Map<String, dynamic> stats) {
    double attendanceRate =
        (stats['overall_attendance_rate'] as num).toDouble();
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [Colors.blue[800]!, Colors.blue[500]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )),
        child: Column(
          children: [
            const Text("Overall Statistics",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            const SizedBox(height: 20),
            CircularPercentIndicator(
              radius: 70.0,
              lineWidth: 12.0,
              percent: attendanceRate / 100,
              center: Text("${attendanceRate.toStringAsFixed(1)}%",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Colors.white)),
              progressColor: Colors.white,
              backgroundColor: Colors.white.withOpacity(0.3),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                    "Enrolled", stats['total_classes_enrolled'].toString(),
                    color: Colors.white),
                _buildStatItem(
                    "Attended", stats['total_sessions_attended'].toString(),
                    color: Colors.white),
                _buildStatItem(
                    "Missed", stats['total_sessions_missed'].toString(),
                    color: Colors.white),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildClassStatCard(Map<String, dynamic> detail) {
    final timetable = detail['timetable_info'];
    final stats = detail['class_stats'];
    double attendanceRate = (stats['attendance_rate'] as num).toDouble();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(timetable['subject'],
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text("Instructor: ${timetable['instructor_name']}",
                style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 16),
            LinearPercentIndicator(
              percent: attendanceRate / 100,
              lineHeight: 15,
              center: Text("${attendanceRate.toStringAsFixed(1)}% Attended",
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
              progressColor: Colors.blueAccent,
              backgroundColor: Colors.grey[300],
              barRadius: const Radius.circular(10),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Attended: ${stats['sessions_attended']}"),
                Text("Missed: ${stats['sessions_missed']}"),
                Text("Total: ${stats['total_sessions_occurred']}"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value,
      {Color color = Colors.black}) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(color: color.withOpacity(0.8))),
      ],
    );
  }
}
