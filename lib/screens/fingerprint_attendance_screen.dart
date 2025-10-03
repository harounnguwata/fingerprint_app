import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/timetable.dart';
import '../models/student.dart';
import '../utils/time_utils.dart';

class FingerprintAttendanceScreen extends StatefulWidget {
  final Student student;
  const FingerprintAttendanceScreen({Key? key, required this.student}) : super(key: key);

  @override
  State<FingerprintAttendanceScreen> createState() => _FingerprintAttendanceScreenState();
}

class _FingerprintAttendanceScreenState extends State<FingerprintAttendanceScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  List<Timetable> _todayClasses = [];
  bool _isLoading = true;
  bool _isAuthenticating = false;
  String? _errorMessage;
  String? _successMessage;
  bool _hasFingerprints = false;

  @override
  void initState() {
    super.initState();
    _loadTodayClasses();
    _checkFingerprints();
  }

  Future<void> _loadTodayClasses() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final today = DateTime.now().weekday;
      final timetables = await ApiService.getTimetablesByDays([today]);
      setState(() {
        _todayClasses = timetables[today] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _checkFingerprints() async {
    try {
      final response = await ApiService.getStudentFingerprints(widget.student.studentId);
      setState(() {
        _hasFingerprints = (response['fingerprints'] as List).isNotEmpty;
      });
    } catch (e) {
      setState(() {
        _hasFingerprints = false;
      });
    }
  }

  Future<void> _markAttendanceWithFingerprint(Timetable timetable) async {
    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // Authenticate with biometric
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to mark attendance for ${timetable.subject}',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!authenticated) {
        setState(() {
          _errorMessage = 'Biometric authentication failed';
          _isAuthenticating = false;
        });
        return;
      }

      // Generate fingerprint data for this session
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fingerprintData = '${widget.student.studentId}_${timestamp}_${_generateRandomString()}';

      // Mark attendance using fingerprint
      final response = await ApiService.markAttendanceWithFingerprint(fingerprintData, timetable.id, 'Africa/Nairobi');
      
      // Parse the response to show detailed information
      final attendance = response['attendance'];
      final status = attendance['status'] ?? 'unknown';
      final timeIn = attendance['time_in'] ?? 'N/A';
      
      String statusMessage = 'Attendance marked successfully for ${timetable.subject}!';
      if (status == 'on_time') {
        statusMessage = 'Attendance marked successfully for ${timetable.subject}! (On time)';
      } else if (status == 'late') {
        statusMessage = 'Attendance marked successfully for ${timetable.subject}! (Late)';
      } else if (status == 'very_late') {
        statusMessage = 'Attendance marked successfully for ${timetable.subject}! (Very late)';
      }

      setState(() {
        _successMessage = '$statusMessage\nTime: $timeIn';
        _isAuthenticating = false;
      });

      // Reload classes to update status
      await _loadTodayClasses();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isAuthenticating = false;
      });
    }
  }

  String _generateRandomString() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return String.fromCharCodes(
      Iterable.generate(16, (_) => chars.codeUnitAt(random % chars.length)),
    );
  }

  bool _isClassActive(Timetable timetable) {
    return TimeUtils.isClassActive(timetable.startTime, timetable.endTime);
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[800]!, Colors.blue[600]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Icon(
                  Icons.fingerprint,
                  size: 30,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fingerprint Attendance',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Welcome, ${widget.student.name}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!_hasFingerprints)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange[300]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No fingerprints registered. Please register your fingerprint first.',
                      style: TextStyle(color: Colors.orange[100]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildClassCard(Timetable timetable) {
    final isActive = _isClassActive(timetable);
    final canMarkAttendance = isActive && _hasFingerprints;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isActive ? Colors.green : Colors.grey[300]!,
            width: isActive ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timetable.subject,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        timetable.room,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green : Colors.grey[400],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isActive ? 'ACTIVE' : 'INACTIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${timetable.startTime} - ${timetable.endTime}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const Spacer(),
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  timetable.room,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: canMarkAttendance && !_isAuthenticating
                    ? () => _markAttendanceWithFingerprint(timetable)
                    : null,
                icon: _isAuthenticating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.fingerprint),
                label: Text(_isAuthenticating
                    ? 'Authenticating...'
                    : canMarkAttendance
                        ? 'Mark Attendance'
                        : !_hasFingerprints
                            ? 'Register Fingerprint First'
                            : 'Class Not Active'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: canMarkAttendance ? Colors.blue[800] : Colors.grey[400],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoFingerprintWarning() {
    if (_hasFingerprints) return const SizedBox.shrink();

    return Card(
      color: Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(Icons.fingerprint, size: 48, color: Colors.orange[600]),
            const SizedBox(height: 12),
            Text(
              'No Fingerprints Registered',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You need to register your fingerprint before you can mark attendance using biometric authentication.',
              style: TextStyle(color: Colors.orange[700]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    '/fingerprint-registration',
                    arguments: {
                      'studentId': widget.student.studentId,
                      'studentName': widget.student.name,
                    },
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Register Fingerprint'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange[600],
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
                            const SizedBox(height: 16),
                            Text(
                              'Error Loading Classes',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _errorMessage!,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadTodayClasses,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildNoFingerprintWarning(),
                            if (_hasFingerprints) ...[
                              const SizedBox(height: 16),
                              const Text(
                                'Today\'s Classes',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (_todayClasses.isEmpty)
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(32),
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.event_busy,
                                          size: 64,
                                          color: Colors.grey[400],
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No Classes Today',
                                          style: Theme.of(context).textTheme.titleLarge,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'You have no classes scheduled for today',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.grey[600],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ..._todayClasses.map(_buildClassCard),
                            ],
                            if (_successMessage != null) ...[
                              const SizedBox(height: 16),
                              Card(
                                color: Colors.green[50],
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle, color: Colors.green[700]),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          _successMessage!,
                                          style: TextStyle(color: Colors.green[700]),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Card(
                                color: Colors.red[50],
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Icon(Icons.error_outline, color: Colors.red[700]),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: TextStyle(color: Colors.red[700]),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
