import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../models/student.dart';
import '../models/attendance.dart';
import '../services/api_service.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final TextEditingController _searchController = TextEditingController();
  List<Student> _students = [];
  List<Student> _filteredStudents = [];
  bool _isLoading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      final students = await ApiService.getStudents();
      setState(() {
        _students = students;
        _filterStudents();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load students: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterStudents() {
    if (_searchQuery.isEmpty) {
      _filteredStudents = _students;
    } else {
      _filteredStudents = _students
          .where((student) =>
              student.fullName
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()) ||
              student.email
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()) ||
              student.studentId
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()))
          .toList();
    }
  }

  Future<void> _markAttendance(Student student) async {
    setState(() => _isLoading = true);
    try {
      final bool canAuthenticateWithBiometrics =
          await _localAuth.canCheckBiometrics;
      final bool canAuthenticate =
          canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        throw Exception('Device does not support biometric authentication');
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan your fingerprint to mark attendance',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        try {
          // First, get the stored fingerprint data for this student
          final fingerprintResponse =
              await ApiService.getStudentFingerprint(student.studentId);

          if (fingerprintResponse == null ||
              !fingerprintResponse.containsKey('fingerprints') ||
              (fingerprintResponse['fingerprints'] as List).isEmpty) {
            throw Exception(
                'No fingerprint data found. Please register your fingerprint first.');
          }

          // Get the fingerprint data from the first fingerprint
          final fingerprints = fingerprintResponse['fingerprints'] as List;
          final fingerprintData =
              fingerprints.first['fingerprint_data'] as String;

          // Record attendance with the stored fingerprint data
          final response = await ApiService.recordAttendance(
            student.studentId,
            fingerprintData,
          );

          if (mounted) {
            // Parse the response times
            final timeIn = DateTime.parse(response['attendance']['time_in']);
            final startTime =
                DateTime.parse(response['timetable']['start_time']);
            final endTime = DateTime.parse(response['timetable']['end_time']);

            // Format times for display (convert UTC to local)
            final timeInLocal = timeIn.toLocal();
            final startTimeLocal = startTime.toLocal();
            final endTimeLocal = endTime.toLocal();
            final timeFormatter = DateFormat('hh:mm a');

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Attendance marked for ${student.fullName}'),
                    Text(
                      'Time: ${timeFormatter.format(timeInLocal)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Class: ${response['timetable']['subject']} (${timeFormatter.format(startTimeLocal)} - ${timeFormatter.format(endTimeLocal)})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 5),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to mark attendance: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Mark Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: () => Navigator.pushNamed(context, '/staff/login'),
            tooltip: 'Staff Login',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStudents,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, email, or student ID...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _filterStudents();
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _filterStudents();
                });
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: SpinKitDoubleBounce(
                      color: Colors.blue,
                      size: 50.0,
                    ),
                  )
                : _filteredStudents.isEmpty
                    ? Center(
                        child: Text(
                          _searchQuery.isEmpty
                              ? 'No students registered'
                              : 'No students found',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredStudents.length,
                        itemBuilder: (context, index) {
                          final student = _filteredStudents[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                child: Text(
                                  student.fullName[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(student.fullName),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(student.email),
                                  Text(
                                    'ID: ${student.studentId}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.fingerprint),
                                onPressed: () => _markAttendance(student),
                                tooltip: 'Mark attendance',
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/register')
              .then((_) => _loadStudents());
        },
        child: const Icon(Icons.person_add),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
