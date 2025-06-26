import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/student.dart';
import '../models/attendance.dart';
import '../models/staff.dart';
import '../models/timetable.dart';

class ApiService {
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:8000/api';

  static String? _authToken;

  static void setAuthToken(String token) {
    _authToken = token;
  }

  static Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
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

  // Store fingerprint
  static Future<String> storeFingerprint(
      String studentId, String fingerprintData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/fingerprints'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'student_id': studentId,
        'fingerprint_data': fingerprintData,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body);
      return data['fingerprint']['id'];
    } else {
      throw Exception('Failed to store fingerprint: ${response.body}');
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
      _authToken = null;
    } else {
      throw Exception('Logout failed');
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
      String email, String password) async {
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
  static Future<void> signAttendance(
      String timetableId, String studentId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/attendance/sign'),
      headers: _headers,
      body: jsonEncode({
        'timetable_id': timetableId,
        'student_id': studentId,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to sign attendance: ${response.body}');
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
}
