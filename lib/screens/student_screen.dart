import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/api_service.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import 'student_main_content.dart';
import '../models/student.dart';
import 'password_reset_screen.dart';
import 'fingerprint_registration_screen.dart';
import 'fingerprint_attendance_screen.dart';
import '../utils/time_utils.dart';
import 'dart:math';
import 'dart:async';

// Global keys to access tabs for refreshing
final GlobalKey<_StudentStatusTabState> _statusTabKey = GlobalKey<_StudentStatusTabState>();
final GlobalKey<_StudentStatsTabState> _statsTabKey = GlobalKey<_StudentStatsTabState>();

// Main Screen Widget
class StudentScreen extends StatefulWidget {
  final String? studentId;
  const StudentScreen({Key? key, this.studentId}) : super(key: key);

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  Map<String, dynamic>? userData;
  int _currentPageIndex = 1; // Start with dashboard (index 1)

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
      await ApiService.logout();
    } catch (e) {
      // Handle error, maybe show a snackbar
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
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
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _navigateToPage(int pageIndex) {
    setState(() {
      _currentPageIndex = pageIndex;
    });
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

    // Create Student object for fingerprint features
    Student? student;
    try {
      final studentData = userData?['student'];
      if (studentData != null) {
        // Create a proper student data structure for fromJson
        final studentJson = {
          'id': studentData['id'] ?? studentId,
          'user_id': studentData['user_id'] ?? '',
          'student_id': studentData['student_id'] ?? studentId,
          'full_name': studentData['full_name'] ?? studentName,
          'fingerprint_id': studentData['fingerprint_id'],
          'created_at': studentData['created_at'] ?? DateTime.now().toIso8601String(),
          'updated_at': studentData['updated_at'] ?? DateTime.now().toIso8601String(),
          'user': {
            'name': studentName,
            'email': studentEmail,
          }
        };
        student = Student.fromJson(studentJson);
      }
    } catch (e) {
      // Fallback to manual construction if fromJson fails
      student = Student(
        id: studentId,
        userId: userData?['student']?['user_id'] ?? '',
        studentId: userData?['student']?['student_id'] ?? studentId,
        fullName: studentName,
        name: studentName,
        email: studentEmail,
        fingerprintId: userData?['student']?['fingerprint_id'],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    final List<Widget> pages = [
      StudentMainContent(studentId: studentId),
      StudentDashboardTab(studentId: studentId),
      StudentStatusTab(key: _statusTabKey, studentId: studentId),
      StudentStatsTab(key: _statsTabKey, studentId: studentId),
    ];

    return Scaffold(
      backgroundColor: Colors.blue[800],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("Hi, $studentName",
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
              leading: const Icon(Icons.schedule),
              title: const Text('Class Schedule'),
              onTap: () {
                Navigator.pop(context); // Close drawer
                Navigator.pushNamed(context, '/timetable');
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Dashboard'),
              selected: _currentPageIndex == 1,
              onTap: () {
                Navigator.pop(context);
                _navigateToPage(1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.class_),
              title: const Text('Classes'),
              selected: _currentPageIndex == 0,
              onTap: () {
                Navigator.pop(context);
                _navigateToPage(0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('Attendance Status'),
              selected: _currentPageIndex == 2,
              onTap: () {
                Navigator.pop(context);
                _navigateToPage(2);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('My Stats'),
              selected: _currentPageIndex == 3,
              onTap: () {
                Navigator.pop(context);
                _navigateToPage(3);
              },
            ),
            const Divider(),
            if (student != null) ...[
              ListTile(
                leading: const Icon(Icons.fingerprint),
                title: const Text('Fingerprint Registration'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FingerprintRegistrationScreen(
                        studentId: student!.studentId,
                        studentName: student!.name,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.touch_app),
                title: const Text('Fingerprint Attendance'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FingerprintAttendanceScreen(
                        student: student!,
                      ),
                    ),
                  );
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Reset Password'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PasswordResetScreen()),
                );
              },
            ),
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return ListTile(
                  leading: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
                  title: const Text('Theme'),
                  trailing: Switch(
                    value: themeProvider.isDarkMode,
                    onChanged: (value) => themeProvider.toggleTheme(),
                  ),
                );
              },
            ),
            Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return ListTile(
                  leading: const Icon(Icons.language),
                  title: const Text('Language'),
                  trailing: DropdownButton<Locale>(
                    value: languageProvider.getValidLocale(),
                    onChanged: (Locale? newLocale) {
                      if (newLocale != null) {
                        languageProvider.setLanguage(newLocale);
                      }
                    },
                    items: languageProvider.supportedLocales.map((Locale locale) {
                      return DropdownMenuItem<Locale>(
                        value: locale,
                        child: Text(languageProvider.getLanguageName(locale)),
                      );
                    }).toList(),
                    underline: const SizedBox(),
                  ),
                );
              },
            ),
            const Divider(),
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
          child: IndexedStack(
            index: _currentPageIndex,
            children: pages,
          ),
        ),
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
  Map<int, List<dynamic>> _classesByDayOfWeek = {}; // 0=Sunday, 1=Monday, etc.
  List<dynamic> _selectedEvents = [];
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _isLoading = true;
  Position? _currentPosition;
  Set<String> _signedAttendanceIds = {}; // Track signed attendance

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchData();
    _loadSignedAttendance();
    // Location service disabled - removed _getCurrentLocation() call
  }

  Future<void> _getCurrentLocation() async {
    try {
      _currentPosition = await Geolocator.getCurrentPosition();
      setState(() {});
    } catch (e) {
      // ignore location error
    }
  }

  // Load existing signed attendance from API
  Future<void> _loadSignedAttendance() async {
    try {
      final attendance = await ApiService.getStudentAttendance(widget.studentId!);
      setState(() {
        // Mark all existing attendance records as signed
        for (var record in attendance) {
          if (record['timetable_id'] != null) {
            _signedAttendanceIds.add(record['timetable_id']);
          }
        }
      });
    } catch (e) {
      // Ignore errors - attendance might not be loaded yet
      print('Debug - Could not load existing attendance: $e');
    }
  }

  // Method to refresh attendance data across all tabs
  void _refreshAttendanceData() {
    // Refresh dashboard data
    _fetchData();
    
    // Refresh status and stats tabs
    _statusTabKey.currentState?.refreshAttendance();
    _statsTabKey.currentState?.refreshStats();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.getWeekTimetable();
      if (!mounted) return;

      // Debug: Print the API response structure
      print('Debug - API Response: $response');

      final classesByDayOfWeek = <int, List<dynamic>>{};
      final days = [
        'sunday',    // 0
        'monday',    // 1
        'tuesday',   // 2
        'wednesday', // 3
        'thursday',  // 4
        'friday',    // 5
        'saturday'   // 6
      ];

      for (int i = 0; i < days.length; i++) {
        final dayName = days[i];
        final classList = response[dayName] ?? [];
        classesByDayOfWeek[i] = List.from(classList);
        
        // Debug: Print sample class data for each day
        if (classList.isNotEmpty) {
          print('Debug - $dayName classes: ${classList.first}');
        }
      }

      setState(() {
        _classesByDayOfWeek = classesByDayOfWeek;
        _selectedEvents = _getEventsForDay(_selectedDay!);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> _getEventsForDay(DateTime day) {
    // Get day of week (0=Sunday, 1=Monday, etc.)
    final dayOfWeek = day.weekday % 7;
    return _classesByDayOfWeek[dayOfWeek] ?? [];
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
    // Time restrictions removed - allow signing at any time
    return true;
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
      // Check if user is authenticated first
      if (!ApiService.isAuthenticated()) {
        _showDialog('You are not logged in. Please log in again.');
        return;
      }
      
      // Test if token is still valid
      final isTokenValid = await ApiService.isTokenValid();
      if (!isTokenValid) {
        _showDialog('Your session has expired. Please log in again.');
        // Clear the invalid token and redirect to login
        await ApiService.clearAuthToken();
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
        return;
      }
      
      final startTimeStr = classData['startTime'];
      if (startTimeStr == null || startTimeStr.isEmpty) {
        _showDialog('Class start time is missing. Please contact admin.');
        return;
      }
      
      final startTime = TimeUtils.parseTimeString(startTimeStr);
      if (startTime == null) {
        _showDialog('Invalid class start time format. Please contact admin.');
        return;
      }
      
      // Time restrictions removed - allow signing at any time
      // final now = DateTime.now();
      // if (now.isBefore(startTime)) {
      //   _showDialog('You cannot sign attendance before the class starts.');
      //   return;
      // }
      // if (!_canSign(startTime)) {
      //   _showDialog('You can only sign within 30 minutes after class starts.');
      //   return;
      // }
      // Location check removed - allow attendance signing without location
      // if (_currentPosition == null) {
      //   await _getCurrentLocation();
      //   if (_currentPosition == null) {
      //     _showDialog('Could not get your location.');
      //     return;
      //   }
      // }
      // Location-based distance check removed - allow attendance signing from anywhere
      // final classLat = classData['latitude'] ?? classData['latitude:'];
      // final classLon = classData['longitude'] ?? classData['longitude:'];
      // final distance = _calculateDistance(
      //   _currentPosition!.latitude,
      //   _currentPosition!.longitude,
      //   classLat is String ? double.parse(classLat) : classLat,
      //   classLon is String ? double.parse(classLon) : classLon,
      // );
      // const double allowedSignDistanceMeters = 100;
      // if (distance > allowedSignDistanceMeters) {
      //   _showDialog('You are too far from the venue to sign.');
      //   return;
      // }
      final authenticated = await _authenticateWithFingerprint();
      if (!authenticated) {
        _showDialog('Fingerprint authentication failed.');
        return;
      }
      final response = await ApiService.signAttendance(classData['id'], 'Africa/Nairobi');
      
      // Parse the response to show detailed information
      final attendance = response['attendance'];
      final timetable = response['timetable'];
      final status = attendance['status'] ?? 'unknown';
      final timeIn = attendance['time_in'] ?? 'N/A';
      
      String statusMessage = 'Attendance signed successfully!';
      if (status == 'on_time') {
        statusMessage = 'Attendance signed successfully! (On time)';
      } else if (status == 'late') {
        statusMessage = 'Attendance signed successfully! (Late)';
      } else if (status == 'very_late') {
        statusMessage = 'Attendance signed successfully! (Very late)';
      }
      
      _showDialog('$statusMessage\nTime: $timeIn', success: true);
      
      // Mark this attendance as signed
      setState(() {
        _signedAttendanceIds.add(classData['id']);
      });
      
      // Refresh attendance status and stats after successful signing
      _refreshAttendanceData();
      
      // Also refresh stats specifically to update the counts
      _statsTabKey.currentState?.refreshStats();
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
    // Try both camelCase and snake_case field names
    final startTimeStr = classData['startTime'] ?? classData['start_time'];
    final endTimeStr = classData['endTime'] ?? classData['end_time'];
    
    // Parse the time strings to DateTime objects
    final startTime = TimeUtils.parseTimeString(startTimeStr);
    final endTime = TimeUtils.parseTimeString(endTimeStr);
    
    // Debug: Print the actual time strings to understand the format
    print('Debug - startTimeStr: "$startTimeStr", endTimeStr: "$endTimeStr"');
    print('Debug - startTime: $startTime, endTime: $endTime');
    
    // Use the proper time utility for accurate calculations
    String timeInfo = '';
    if (startTime != null && endTime != null && startTimeStr != null && endTimeStr != null && 
        startTimeStr.isNotEmpty && endTimeStr.isNotEmpty) {
      // Get timezone from class data if available
      final timezone = classData['timezone'] as String?;
      final timeStatus = TimeUtils.getDetailedTimeStatus(startTimeStr, endTimeStr, timezone: timezone);
      timeInfo = timeStatus['message'] as String;
    }
    // Distance calculation disabled - location service not required
    double? distance;
    // if (_currentPosition != null &&
    //     classData['latitude'] != null &&
    //     classData['longitude'] != null) {
    //   final classLat = classData['latitude'] ?? classData['latitude:'];
    //   final classLon = classData['longitude'] ?? classData['longitude:'];
    //   distance = _calculateDistance(
    //     _currentPosition!.latitude,
    //     _currentPosition!.longitude,
    //     classLat is String ? double.parse(classLat) : classLat,
    //     classLon is String ? double.parse(classLon) : classLon,
    //   );
    // }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child:                 Text(
                    classData['title'] ?? classData['subject'] ?? classData['subject_name'] ?? 'No Title',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    startTime != null && endTime != null
                        ? '${DateFormat.Hm().format(startTime)} - ${DateFormat.Hm().format(endTime)}'
                        : (classData['time'] ?? ''),
                    style: TextStyle(
                        color: Colors.blue[800], 
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                )
              ],
            ),
            const SizedBox(height: 8),
            _buildCompactInfoRow(
                Icons.location_on, 'Room: ${classData['location'] ?? classData['room'] ?? 'N/A'}'),
            _buildCompactInfoRow(Icons.person,
                'Instructor: ${classData['instructor'] ?? classData['instructor_name'] ?? 'N/A'}'),
            if (distance != null)
              _buildCompactInfoRow(Icons.social_distance,
                  'Distance: ${distance.toStringAsFixed(1)}m'),
            // Time description removed as requested
            // if (timeInfo.isNotEmpty && timeInfo != 'Time not available') 
            //   _buildCompactInfoRow(Icons.access_time, timeInfo),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _signedAttendanceIds.contains(classData['id']) 
                    ? null 
                    : () => _signAttendance(classData),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _signedAttendanceIds.contains(classData['id']) 
                      ? Colors.grey 
                      : Colors.green,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                icon: Icon(
                  _signedAttendanceIds.contains(classData['id']) 
                      ? Icons.check_circle 
                      : Icons.fingerprint, 
                  size: 18
                ),
                label: Text(
                  _signedAttendanceIds.contains(classData['id']) 
                      ? 'Attendance Signed' 
                      : 'Sign Attendance'
                ),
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

  Widget _buildCompactInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.black54),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text, 
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
                        "Classes for ${_selectedDay != null
                                ? DateFormat.EEEE().format(_selectedDay!) // Show day name (Monday, Tuesday, etc.)
                                : ''}",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18)),
                    if (_selectedEvents.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue[100],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${_selectedEvents.length} classes',
                          style: TextStyle(
                            color: Colors.blue[800],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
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
                    : _buildEmptyState(),
              ),
            ],
          );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No classes for this day',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Select a different date from the calendar above',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TableCalendar(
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
          outsideDaysVisible: false,
          weekendTextStyle: TextStyle(
            color: Colors.red[400],
            fontWeight: FontWeight.w500,
          ),
          defaultTextStyle: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
          todayDecoration: BoxDecoration(
            color: Colors.blue[200],
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.blue[400]!,
              width: 2,
            ),
          ),
          selectedDecoration: BoxDecoration(
            color: Colors.blue[800],
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.blue[300]!,
                spreadRadius: 2,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          markerDecoration: BoxDecoration(
            color: Colors.red[400],
            shape: BoxShape.circle,
          ),
          markersMaxCount: 3,
          markerSize: 6,
          cellMargin: const EdgeInsets.all(4),
        ),
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          leftChevronIcon: Icon(
            Icons.chevron_left,
            color: Colors.white,
            size: 28,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right,
            color: Colors.white,
            size: 28,
          ),
          decoration: BoxDecoration(
            color: Colors.blue[800],
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: Colors.blue[800],
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          weekendStyle: TextStyle(
            color: Colors.red[400],
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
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

  // Public method to refresh attendance data
  void refreshAttendance() {
    _fetchAttendance();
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
                        if (record['time_in'] != null)
                          Text('Time: ${record['time_in']}',
                              style: const TextStyle(color: Colors.grey, fontSize: 12)),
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

// Redesigned Stats Tab with Weekly Charts
class StudentStatsTab extends StatefulWidget {
  final String? studentId;
  const StudentStatsTab({Key? key, required this.studentId}) : super(key: key);

  @override
  _StudentStatsTabState createState() => _StudentStatsTabState();
}

class _StudentStatsTabState extends State<StudentStatsTab> with TickerProviderStateMixin {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _stats;
  late TabController _tabController;
  List<Map<String, dynamic>> _weeklyData = [];
  String _selectedSemester = 'Current';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    if (widget.studentId != null) {
      _fetchStats();
      _generateWeeklyData();
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = "Student ID not found.";
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      // Always calculate stats from local data to ensure accuracy
      await _calculateStatsFromLocalData();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  // Calculate stats from local timetable and attendance data
  Future<void> _calculateStatsFromLocalData() async {
    try {
      // Get timetable data
      final response = await ApiService.getWeekTimetable();
      final days = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];
      
      int totalClasses = 0;
      int attendedClasses = 0;
      
      // Count total classes and attended classes
      for (final day in days) {
        final classList = response[day] ?? [];
        totalClasses += (classList.length as int);
        
        // Count attended classes (where studentsPresent > 0)
        for (final classData in classList) {
          final studentsPresent = classData['studentsPresent'] ?? 0;
          if (studentsPresent > 0) {
            attendedClasses++;
          }
        }
      }
      
      final missedClasses = totalClasses - attendedClasses;
      final attendanceRate = totalClasses > 0 ? (attendedClasses / totalClasses * 100).round() : 0;
      
      setState(() {
        _stats = {
          'total_classes_enrolled': totalClasses,
          'total_sessions_attended': attendedClasses,
          'total_sessions_missed': missedClasses,
          'attendance_rate': attendanceRate,
        };
        _isLoading = false;
      });
      
      print('Debug - Calculated stats: Total: $totalClasses, Attended: $attendedClasses, Missed: $missedClasses, Rate: $attendanceRate%');
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to calculate stats: $e';
        _isLoading = false;
      });
    }
  }

  // Public method to refresh stats data
  void refreshStats() {
    _fetchStats();
  }

  void _generateWeeklyData() {
    // Generate sample weekly data - in real app, this would come from API
    final weeks = ['Week 1', 'Week 2', 'Week 3', 'Week 4', 'Week 5', 'Week 6', 'Week 7', 'Week 8'];
    final random = Random();
    
    _weeklyData = weeks.map((week) {
      final attendance = random.nextInt(5) + 1; // 1-5 classes per week
      final attended = random.nextInt(attendance + 1); // 0 to attendance
      return {
        'week': week,
        'attendance': attendance,
        'attended': attended,
        'rate': attendance > 0 ? (attended / attendance * 100).round() : 0,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!));
    }

    return Container(
      color: const Color(0xFFF5F6FA),
      child: Column(
        children: [
          // Semester Selector
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text(
                  'Semester: ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                DropdownButton<String>(
                  value: _selectedSemester,
                  items: ['Current', 'Previous', 'All Time'].map((String semester) {
                    return DropdownMenuItem<String>(
                      value: semester,
                      child: Text(semester),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedSemester = newValue;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          
          // Tab Bar
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Weekly Report'),
              Tab(text: 'Class Details'),
            ],
          ),
          
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildWeeklyReportTab(),
                _buildClassDetailsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    if (_stats == null) {
      return const Center(child: Text('No stats available.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildOverallStatsCard(_stats ?? {}),
        const SizedBox(height: 24),
        _buildQuickStatsGrid(),
      ],
    );
  }

  Widget _buildWeeklyReportTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildWeeklyAttendanceChart(),
        const SizedBox(height: 20),
        _buildWeeklyDataTable(),
      ],
    );
  }

  Widget _buildClassDetailsTab() {
    if (_stats == null) {
      return const Center(child: Text('No stats available.'));
    }

    final classDetails = (_stats?['class_details'] as List?) ?? [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          "Class Details",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ...classDetails.map((detail) => _buildClassStatCard(detail)),
      ],
    );
  }

  Widget _buildQuickStatsGrid() {
    if (_stats == null) return const SizedBox.shrink();
    
    final stats = _stats?['overall_stats'] ?? {};
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildQuickStatCard(
          'Total Classes',
          stats['total_classes_enrolled']?.toString() ?? '0',
          Icons.class_,
          Colors.blue,
        ),
        _buildQuickStatCard(
          'Attended',
          stats['total_sessions_attended']?.toString() ?? '0',
          Icons.check_circle,
          Colors.green,
        ),
        _buildQuickStatCard(
          'Missed',
          stats['total_sessions_missed']?.toString() ?? '0',
          Icons.cancel,
          Colors.red,
        ),
        _buildQuickStatCard(
          'Attendance Rate',
          '${stats['overall_attendance_rate']?.toStringAsFixed(1) ?? '0.0'}%',
          Icons.trending_up,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildQuickStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyAttendanceChart() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Attendance Report',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}%');
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              _weeklyData[value.toInt()]['week'],
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: _weeklyData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: data['rate'].toDouble(),
                          color: _getAttendanceColor(data['rate']),
                          width: 20,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4),
                            topRight: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getAttendanceColor(int rate) {
    if (rate >= 80) return Colors.green;
    if (rate >= 60) return Colors.orange;
    return Colors.red;
  }

  Widget _buildWeeklyDataTable() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ..._weeklyData.map((weekData) => _buildWeeklyDataRow(weekData)),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyDataRow(Map<String, dynamic> weekData) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              weekData['week'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text('${weekData['attended']}/${weekData['attendance']}'),
          ),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _getAttendanceColor(weekData['rate']),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text('${weekData['rate']}%'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallStatsCard(Map<String, dynamic> stats) {
    double attendanceRate =
        ((stats['attendance_rate'] ?? stats['overall_attendance_rate'] ?? 0) as num).toDouble();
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
    double attendanceRate = ((stats['attendance_rate'] ?? 0) as num).toDouble();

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
