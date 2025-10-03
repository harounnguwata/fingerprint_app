import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import '../services/api_service.dart';
import '../utils/time_utils.dart';
import 'dart:math';

// Main Content Widget - Shows Classes by Day of Week
class StudentMainContent extends StatefulWidget {
  final String? studentId;
  const StudentMainContent({Key? key, this.studentId}) : super(key: key);

  @override
  State<StudentMainContent> createState() => _StudentMainContentState();
}

class _StudentMainContentState extends State<StudentMainContent> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<int, List<dynamic>> _timetablesByDay = {};
  bool _isLoading = true;
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    
    // Set initial tab to today
    final today = DateTime.now().weekday % 7; // Convert to 0-6 format (Sunday = 0)
    _tabController.index = today;
    
    _fetchData();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

      final timetablesByDay = <int, List<dynamic>>{};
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
        final classList = response[dayName] ?? [];
        timetablesByDay[i] = List.from(classList);
      }

      setState(() {
        _timetablesByDay = timetablesByDay;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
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
    final now = DateTime.now();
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
      
      final now = DateTime.now();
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
    // Try both camelCase and snake_case field names
    final startTimeStr = classData['startTime'] ?? classData['start_time'];
    final endTimeStr = classData['endTime'] ?? classData['end_time'];
    
    // Parse the time strings to DateTime objects
    final startTime = TimeUtils.parseTimeString(startTimeStr);
    final endTime = TimeUtils.parseTimeString(endTimeStr);
    
    // Use the proper time utility for accurate calculations
    String timeInfo = '';
    if (startTime != null && endTime != null && startTimeStr != null && endTimeStr != null && 
        startTimeStr.isNotEmpty && endTimeStr.isNotEmpty) {
      // Get timezone from class data if available
      final timezone = classData['timezone'] as String?;
      final timeStatus = TimeUtils.getDetailedTimeStatus(startTimeStr, endTimeStr, timezone: timezone);
      timeInfo = timeStatus['message'] as String;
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
                    classData['title'] ?? classData['subject'] ?? classData['subject_name'] ?? 'No Title',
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
                Icons.location_on, 'Room: ${classData['location'] ?? classData['room'] ?? 'N/A'}'),
            _buildInfoRow(Icons.person,
                'Instructor: ${classData['instructor'] ?? classData['instructor_name'] ?? 'N/A'}'),
            if (distance != null)
              _buildInfoRow(Icons.social_distance,
                  'Distance: ${distance.toStringAsFixed(1)} meters'),
            if (timeInfo.isNotEmpty && timeInfo != 'Time not available') 
              _buildInfoRow(Icons.access_time, timeInfo),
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

  String _getDayName(int dayOfWeek) {
    const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    return dayNames[dayOfWeek];
  }

  Widget _buildDayContent(int dayOfWeek) {
    final dayTimetables = _timetablesByDay[dayOfWeek] ?? [];
    final dayName = _getDayName(dayOfWeek);
    final isToday = dayOfWeek == DateTime.now().weekday % 7;

    return Column(
      children: [
        // Day header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isToday 
                ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                : Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isToday ? Icons.today : Icons.calendar_today,
                color: isToday 
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                dayName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: isToday 
                      ? Theme.of(context).colorScheme.primary
                      : null,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (isToday) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'TODAY',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '${dayTimetables.length} classes',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        
        // Classes list
        Expanded(
          child: dayTimetables.isEmpty
              ? _buildEmptyState(context, dayName)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: dayTimetables.length,
                  itemBuilder: (context, index) {
                    final timetable = dayTimetables[index];
                    return _buildClassCard(timetable);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, String dayName) {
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
            'No classes on $dayName',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Enjoy your free time!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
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
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: const [
                  Tab(text: 'Sun'),
                  Tab(text: 'Mon'),
                  Tab(text: 'Tue'),
                  Tab(text: 'Wed'),
                  Tab(text: 'Thu'),
                  Tab(text: 'Fri'),
                  Tab(text: 'Sat'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: List.generate(7, (index) {
                    return _buildDayContent(index);
                  }),
                ),
              ),
            ],
          );
  }
}
