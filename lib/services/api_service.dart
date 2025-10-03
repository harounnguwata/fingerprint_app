import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/student.dart';
import '../models/attendance.dart';
import '../models/staff.dart';
import '../models/timetable.dart';

class ApiService {
  static const _storage = FlutterSecureStorage();
  
  static String get baseUrl {
    // Try to get from environment first
    final envUrl = dotenv.env['API_BASE_URL'];
    if (envUrl != null && envUrl.isNotEmpty) {
      return envUrl;
    }
    
    // Use ngrok URL for public access
    return 'https://unmediative-ken-louvred.ngrok-free.dev/api';
  }
   

  static String? _authToken;

  static void setAuthToken(String token) {
    _authToken = token;
    // Persist token to secure storage
    _storage.write(key: 'auth_token', value: token);
    print('Debug - Auth token set and saved to storage');
  }

  // Load token from secure storage
  static Future<void> loadAuthToken() async {
    _authToken = await _storage.read(key: 'auth_token');
    print('Debug - Loaded auth token: ${_authToken != null ? "Token exists" : "No token found"}');
    if (_authToken != null) {
      print('Debug - Token preview: ${_authToken!.substring(0, _authToken!.length > 20 ? 20 : _authToken!.length)}...');
    }
  }

  // Clear token from memory and storage
  static Future<void> clearAuthToken() async {
    _authToken = null;
    await _storage.delete(key: 'auth_token');
  }

  static Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true', // Required for ngrok
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
      print('Debug - Using auth token in headers');
    } else {
      print('Debug - No auth token available for headers');
    }
    return headers;
  }

  // Login user (generic for both staff and students)
  static Future<Map<String, dynamic>> auth(
      String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        setAuthToken(responseData['token']);
        return responseData;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Login failed');
      }
    } catch (e) {
      rethrow;
    }
  }

  // Register a new student
  static Future<Student> registerStudent(String name, String email,
      String studentId, String fullName, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'role': 'student',
        'student_id': studentId,
        'full_name': fullName,
      }),
    );

    if (response.statusCode == 201) {
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      // The API returns user data in the 'user' field
      final userData = responseData['user'] as Map<String, dynamic>;
      // Create a combined data structure that matches our Student model
      final studentData = <String, dynamic>{
        ...userData, // Include all user data
        'user': userData, // Include user data again as a nested object
        'student_id': studentId,
        'full_name': fullName,
        'user_id': userData['id'],
        'fingerprint_id': null,
      };
      return Student.fromJson(studentData);
    } else {
      final errorData = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(errorData['message'] ?? 'Failed to register student');
    }
  }

  // Get all students
  static Future<List<Student>> getStudents() async {
    final response = await http.get(Uri.parse('$baseUrl/students'));

    if (response.statusCode == 200) {
      List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((json) => Student.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load students');
    }
  }

  // Mark attendance
  static Future<Attendance> markAttendance(
      String studentId, String fingerprintId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/attendance'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'student_id': studentId,
        'fingerprint_id': fingerprintId,
      }),
    );

    if (response.statusCode == 201) {
      return Attendance.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to mark attendance: ${response.body}');
    }
  }


  // Get student's fingerprint data
  static Future<Map<String, dynamic>?> getStudentFingerprint(
      String studentId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/fingerprints/student/$studentId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData; // Return the entire response which includes 'message' and 'fingerprints'
      } else if (response.statusCode == 404) {
        return null; // No fingerprint found
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(
            errorData['message'] ?? 'Failed to get fingerprint data');
      }
    } catch (e) {
      throw Exception('Failed to get fingerprint data: ${e.toString()}');
    }
  }

  // Record attendance with fingerprint
  static Future<Map<String, dynamic>> recordAttendance(
      String studentId, String fingerprintData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/attendance/record'),
        headers: _headers,
        body: jsonEncode({
          'student_id': studentId,
          'fingerprint_data': fingerprintData,
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return responseData;
      } else {
        throw Exception(
            responseData['message'] ?? 'Failed to record attendance');
      }
    } catch (e) {
      if (e.toString().contains('<!DOCTYPE html>')) {
        throw Exception(
            'Server error: Please check your connection or contact support');
      }
      throw Exception('Failed to record attendance: ${e.toString()}');
    }
  }

  // Get timetable attendance
  static Future<List<Attendance>> getTimetableAttendance(
      String timetableId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/attendance/timetable/$timetableId'),
    );

    if (response.statusCode == 200) {
      List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((json) => Attendance.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load timetable attendance');
    }
  }

  // Approve attendance
  static Future<void> approveAttendance(String attendanceId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/attendance/$attendanceId/approve'),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to approve attendance: ${response.body}');
    }
  }

  // Staff login
  static Future<Staff> staffLogin(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: _headers,
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final userData = responseData['user'];
      userData['token'] = responseData['token'];
      final staff = Staff.fromJson(userData);
      setAuthToken(responseData['token']);
      return staff;
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Login failed');
    }
  }

  // Staff logout
  static Future<void> staffLogout() async {
    if (_authToken == null) return;

    final response = await http.post(
      Uri.parse('$baseUrl/auth/logout'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      await clearAuthToken();
    } else {
      throw Exception('Logout failed');
    }
  }

  // Generic logout (for both staff and students)
  static Future<void> logout() async {
    await clearAuthToken();
  }

  // Check if user is authenticated
  static bool isAuthenticated() {
    return _authToken != null;
  }

  // Get current auth token (for debugging)
  static String? getCurrentToken() {
    return _authToken;
  }

  // Test if current token is valid
  static Future<bool> isTokenValid() async {
    if (_authToken == null) return false;
    
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/timetables/week'),
        headers: _headers,
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Get all timetables
  static Future<List<Timetable>> getTimetables() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/staff/timetables'),
        headers: _headers,
      );

      print('Timetables Response Status: ${response.statusCode}');
      print('Timetables Response Body: ${response.body}');

      if (response.statusCode == 200) {
        List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((json) => Timetable.fromJson(json)).toList();
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ??
            errorData['error'] ??
            'Failed to load timetables');
      }
    } catch (e) {
      print('Error fetching timetables: $e');
      throw Exception('Failed to load timetables: ${e.toString()}');
    }
  }

  // Create timetable
  static Future<Timetable> createTimetable(
      Map<String, dynamic> timetableData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/staff/timetables'),
      headers: _headers,
      body: jsonEncode(timetableData),
    );

    if (response.statusCode == 201) {
      return Timetable.fromJson(jsonDecode(response.body));
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Failed to create timetable');
    }
  }

  // Update timetable
  static Future<Timetable> updateTimetable(
      String id, Map<String, dynamic> timetableData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/staff/timetables/$id'),
      headers: _headers,
      body: jsonEncode(timetableData),
    );

    if (response.statusCode == 200) {
      return Timetable.fromJson(jsonDecode(response.body));
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Failed to update timetable');
    }
  }

  // Delete timetable
  static Future<void> deleteTimetable(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/staff/timetables/$id'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Failed to delete timetable');
    }
  }

  // Generic login for both staff and students
  static Future<Map<String, dynamic>> login(
      String identifier, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: _headers,
      body: jsonEncode({
        'email': identifier, // Use email field name
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      setAuthToken(responseData['token']);
      return responseData;
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Login failed');
    }
  }

  // Get today's timetable for student
  static Future<Map<String, dynamic>> getTodayTimetable() async {
    final response = await http.get(
      Uri.parse('$baseUrl/timetables/today'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch today\'s timetable');
    }
  }

  // Sign attendance for student
  static Future<Map<String, dynamic>> signAttendance(
      String? timetableId, String timezone) async {
    print('Debug - Signing attendance with timetableId: $timetableId, timezone: $timezone');
    print('Debug - Auth token available: ${_authToken != null}');
    
    final response = await http.post(
      Uri.parse('$baseUrl/attendance/sign'),
      headers: _headers,
      body: jsonEncode({
        'timezone': timezone,
        if (timetableId != null) 'timetable_id': timetableId,
      }),
    );
    
    print('Debug - Attendance sign response status: ${response.statusCode}');
    print('Debug - Attendance sign response body: ${response.body}');
    
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Failed to sign attendance');
    }
  }

  // Get weekly timetable for student
  static Future<Map<String, dynamic>> getWeekTimetable() async {
    final response = await http.get(
      Uri.parse('$baseUrl/timetables/week'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch weekly timetable');
    }
  }

  // Get student attendance by student ID
  static Future<List<dynamic>> getStudentAttendance(String studentId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/students/$studentId/attendance'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch student attendance');
    }
  }

  // Get student details by ID
  static Future<Map<String, dynamic>> getStudentDetails(
      String studentId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/students/$studentId'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch student details');
    }
  }

  // Get student stats by ID
  static Future<Map<String, dynamic>> getStudentStats(String studentId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/students/$studentId/stats'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch student stats');
    }
  }

  // Get classes for a staff member
  static Future<Map<String, dynamic>> getStaffClasses(String staffId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/instructors/$staffId/classes'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch staff classes');
    }
  }

  // Get students for a staff member
  static Future<Map<String, dynamic>> getStaffStudents(String staffId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/instructors/$staffId/students'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch staff students');
    }
  }

  // Get attendance report for a staff member
  static Future<Map<String, dynamic>> getStaffAttendanceReport(
      String staffId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/instructors/$staffId/attendance-report'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch staff attendance report');
    }
  }

  // Get timetables by day of week (0-6, where 0 is Sunday)
  static Future<List<Timetable>> getTimetablesByDay(int dayOfWeek) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/timetables/week'),
        headers: _headers,
      );

      print('Timetables by Day Response Status: ${response.statusCode}');
      print('Timetables by Day Response Body: ${response.body}');

      if (response.statusCode == 200) {
        List<dynamic> jsonList = jsonDecode(response.body);
        // Filter timetables by the requested day of week
        final filteredTimetables = jsonList
            .where((timetableJson) => timetableJson['day_of_week'] == dayOfWeek)
            .map((timetableJson) => Timetable.fromJson(timetableJson))
            .toList();
        return filteredTimetables;
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ??
            errorData['error'] ??
            'Failed to load timetables for day');
      }
    } catch (e) {
      print('Error fetching timetables by day: $e');
      throw Exception('Failed to load timetables for day: ${e.toString()}');
    }
  }

  // Get timetables for multiple days
  static Future<Map<int, List<Timetable>>> getTimetablesByDays(List<int> daysOfWeek) async {
    final Map<int, List<Timetable>> result = {};
    
    for (final day in daysOfWeek) {
      try {
        final timetables = await getTimetablesByDay(day);
        result[day] = timetables;
      } catch (e) {
        print('Error fetching timetables for day $day: $e');
        result[day] = [];
      }
    }
    
    return result;
  }

  // Get this week's timetables (all days)
  static Future<Map<int, List<Timetable>>> getThisWeekTimetables() async {
    return await getTimetablesByDays([0, 1, 2, 3, 4, 5, 6]);
  }

  // Scanner API Methods

  // Get current scanner statistics
  static Future<Map<String, dynamic>> getScannerStats() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/scanner/stats'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch scanner stats');
      }
    } catch (e) {
      throw Exception('Failed to fetch scanner stats: ${e.toString()}');
    }
  }

  // Get attendance records for current class
  static Future<List<dynamic>> getCurrentClassAttendance(String classId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/scanner/attendance/$classId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch class attendance');
      }
    } catch (e) {
      throw Exception('Failed to fetch class attendance: ${e.toString()}');
    }
  }

  // Mark attendance using fingerprint
  static Future<Map<String, dynamic>> markAttendanceWithFingerprint(
      String fingerprintData, String timetableId, String timezone) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/attendance/sign'),
        headers: _headers,
        body: jsonEncode({
          'timezone': timezone,
          'timetable_id': timetableId,
          'fingerprint_data': fingerprintData,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to mark attendance');
      }
    } catch (e) {
      throw Exception('Failed to mark attendance: ${e.toString()}');
    }
  }

  // Get last scan details
  static Future<Map<String, dynamic>> getLastScan() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/scanner/last-scan'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        return {'message': 'No scans found'};
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch last scan');
      }
    } catch (e) {
      throw Exception('Failed to fetch last scan: ${e.toString()}');
    }
  }

  // Fingerprint Management API Methods

  // Store fingerprint for a student
  static Future<Map<String, dynamic>> storeFingerprint(
      String studentId, String fingerprintData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/fingerprints'),
        headers: _headers,
        body: jsonEncode({
          'student_id': studentId,
          'fingerprint_data': fingerprintData,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to store fingerprint');
      }
    } catch (e) {
      throw Exception('Failed to store fingerprint: ${e.toString()}');
    }
  }

  // Get fingerprints for a student
  static Future<Map<String, dynamic>> getStudentFingerprints(String studentId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/fingerprints/student/$studentId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        return {'message': 'Student not found', 'fingerprints': []};
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to fetch fingerprints');
      }
    } catch (e) {
      throw Exception('Failed to fetch fingerprints: ${e.toString()}');
    }
  }

  // Delete a fingerprint
  static Future<void> deleteFingerprint(String fingerprintId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/fingerprints/$fingerprintId'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to delete fingerprint');
      }
    } catch (e) {
      throw Exception('Failed to delete fingerprint: ${e.toString()}');
    }
  }

  // Enhanced fingerprint authentication for attendance
  static Future<Map<String, dynamic>> authenticateWithFingerprint(
      String fingerprintData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/fingerprints/authenticate'),
        headers: _headers,
        body: jsonEncode({
          'fingerprint_data': fingerprintData,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        throw Exception('Fingerprint not recognized');
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Authentication failed');
      }
    } catch (e) {
      throw Exception('Fingerprint authentication failed: ${e.toString()}');
    }
  }
}
