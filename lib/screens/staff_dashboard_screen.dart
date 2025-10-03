import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../models/staff.dart';
import '../services/api_service.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import 'password_reset_screen.dart';
import 'scanner_screen.dart';
import '../widgets/scanner_widget.dart';

class StaffDashboardScreen extends StatefulWidget {
  final Staff staff;
  const StaffDashboardScreen({Key? key, required this.staff}) : super(key: key);

  @override
  _StaffDashboardScreenState createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  List<dynamic> _classes = [];
  List<dynamic> _students = [];
  List<dynamic> _attendanceReport = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String? _selectedClassId;
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    try {
      final staffId = widget.staff.id;
      final classesResp = await ApiService.getStaffClasses(staffId);
      final studentsResp = await ApiService.getStaffStudents(staffId);
      final reportResp = await ApiService.getStaffAttendanceReport(staffId);
      setState(() {
        _classes = classesResp['classes'] ?? [];
        _students = studentsResp['students'] ?? [];
        _attendanceReport = reportResp['attendance_report'] ?? [];
        if (_classes.isNotEmpty) {
          _selectedClassId = _classes[0]['id'];
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load data: \\${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    try {
      await ApiService.staffLogout();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to logout: \\${e.toString()}')),
      );
    }
  }

  List<dynamic> get _filteredStudents {
    final studentsInClass = _students.where((s) {
      final report = _attendanceReport.firstWhere(
        (r) =>
            r['student']['id'] == s['id'] &&
            r['class']['id'] == _selectedClassId,
        orElse: () => null,
      );
      return report != null;
    }).toList();
    List<dynamic> filtered = studentsInClass;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((s) {
        final name = s['full_name']?.toLowerCase() ?? '';
        final studentId = s['student_id']?.toLowerCase() ?? '';
        return name.contains(_searchQuery.toLowerCase()) ||
            studentId.contains(_searchQuery.toLowerCase());
      }).toList();
    }
    if (_statusFilter != 'All') {
      filtered = filtered.where((s) {
        final report = _attendanceReport.firstWhere(
          (r) =>
              r['student']['id'] == s['id'] &&
              r['class']['id'] == _selectedClassId,
          orElse: () => null,
        );
        final rate = report != null ? (report['attendance_rate'] ?? 0) : 0;
        if (_statusFilter == 'Good') return rate >= 75;
        if (_statusFilter == 'Warning') return rate >= 50 && rate < 75;
        if (_statusFilter == 'Poor') return rate < 50;
        return true;
      }).toList();
    }
    return filtered;
  }

  Future<void> _generateStudentReport(dynamic student, dynamic report) async {
    try {
      // Create report content
      final reportContent = _createReportContent(student, report);

      // Get the documents directory
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'attendance_report_${student['student_id']}_${DateTime.now().millisecondsSinceEpoch}.txt';
      final file = File('${directory.path}/$fileName');

      // Write report to file
      await file.writeAsString(reportContent);

      if (!mounted) return;

      // Show success dialog with download and share options
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Report Generated'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Report for ${student['full_name']} has been generated.'),
              const SizedBox(height: 8),
              Text('File: $fileName'),
              const SizedBox(height: 16),
              const Text('Choose an option to save or share the report:'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _shareReport(file, student['full_name']);
              },
              icon: const Icon(Icons.share),
              label: const Text('Share'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Report saved as $fileName'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              icon: const Icon(Icons.download),
              label: const Text('Download'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to generate report: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _shareReport(File file, String studentName) async {
    try {
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Attendance Report for $studentName',
        subject: 'Student Attendance Report - $studentName',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to share report: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _createReportContent(dynamic student, dynamic report) {
    final rate = (report['attendance_rate'] ?? 0).toDouble();
    final status = rate >= 75
        ? 'Good'
        : rate >= 50
            ? 'Warning'
            : 'Poor';
    final selectedClass = _classes.firstWhere(
      (c) => c['id'] == _selectedClassId,
      orElse: () => null,
    );

    final buffer = StringBuffer();

    // Header
    buffer.writeln('=' * 60);
    buffer.writeln('STUDENT ATTENDANCE REPORT');
    buffer.writeln('=' * 60);
    buffer.writeln();

    // Student Information
    buffer.writeln('STUDENT INFORMATION:');
    buffer.writeln('-' * 30);
    buffer.writeln('Name: ${student['full_name'] ?? 'N/A'}');
    buffer.writeln('Student ID: ${student['student_id'] ?? 'N/A'}');
    buffer.writeln('Email: ${student['user']?['email'] ?? 'N/A'}');
    buffer.writeln('Department: ${student['department']?['name'] ?? 'N/A'}');
    buffer.writeln();

    // Class Information
    if (selectedClass != null) {
      buffer.writeln('CLASS INFORMATION:');
      buffer.writeln('-' * 30);
      buffer.writeln('Subject: ${selectedClass['subject'] ?? 'N/A'}');
      buffer.writeln('Subject Code: ${selectedClass['subject_code'] ?? 'N/A'}');
      buffer.writeln('Room: ${selectedClass['room'] ?? 'N/A'}');
      buffer.writeln(
          'Schedule: ${selectedClass['start_time'] ?? 'N/A'} - ${selectedClass['end_time'] ?? 'N/A'}');
      buffer.writeln('Day: ${_getDayName(selectedClass['day_of_week'] ?? 0)}');
      buffer
          .writeln('Instructor: ${selectedClass['instructor_name'] ?? 'N/A'}');
      buffer.writeln();
    }

    // Attendance Statistics
    buffer.writeln('ATTENDANCE STATISTICS:');
    buffer.writeln('-' * 30);
    buffer.writeln('Overall Attendance Rate: ${rate.toStringAsFixed(1)}%');
    buffer.writeln('Status: $status');
    buffer.writeln('Sessions Attended: ${report['sessions_attended'] ?? 0}');
    buffer.writeln('Total Sessions: ${report['total_sessions'] ?? 0}');
    buffer.writeln(
        'Sessions Missed: ${(report['total_sessions'] ?? 0) - (report['sessions_attended'] ?? 0)}');
    buffer.writeln();

    // Performance Analysis
    buffer.writeln('PERFORMANCE ANALYSIS:');
    buffer.writeln('-' * 30);
    if (rate >= 75) {
      buffer.writeln('✓ Excellent attendance record');
      buffer.writeln('✓ Student is performing well');
    } else if (rate >= 50) {
      buffer.writeln('⚠ Moderate attendance record');
      buffer.writeln('⚠ Student needs improvement');
    } else {
      buffer.writeln('✗ Poor attendance record');
      buffer.writeln('✗ Student requires immediate attention');
    }
    buffer.writeln();

    // Report Metadata
    buffer.writeln('REPORT METADATA:');
    buffer.writeln('-' * 30);
    buffer.writeln('Generated on: ${DateTime.now().toString()}');
    buffer.writeln('Generated by: ${widget.staff.name}');
    buffer
        .writeln('Academic Year: ${selectedClass?['academic_year'] ?? 'N/A'}');
    buffer.writeln('Semester: ${selectedClass?['semester'] ?? 'N/A'}');
    buffer.writeln();

    buffer.writeln('=' * 60);
    buffer.writeln('END OF REPORT');
    buffer.writeln('=' * 60);

    return buffer.toString();
  }

  String _getDayName(int dayOfWeek) {
    const days = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday'
    ];
    return days[dayOfWeek] ?? 'Unknown';
  }

  Widget _buildStaffInfo() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [Colors.blue[800]!, Colors.blue[500]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white,
              child: Text(
                widget.staff.name.isNotEmpty
                    ? widget.staff.name[0].toUpperCase()
                    : 'S',
                style: TextStyle(
                    color: Colors.blue[800],
                    fontWeight: FontWeight.bold,
                    fontSize: 28),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.staff.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.white)),
                  if (_classes.isNotEmpty)
                    Text(_classes[0]['subject'] ?? '',
                        style: const TextStyle(color: Colors.white70)),
                  if (_classes.isNotEmpty)
                    Text(_classes[0]['department']['name'] ?? '',
                        style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonFormField<String>(
        value: _selectedClassId,
        decoration: const InputDecoration(labelText: 'Select Class'),
        items: _classes.map<DropdownMenuItem<String>>((c) {
          return DropdownMenuItem(
            value: c['id'],
            child: Text(c['subject'] ?? ''),
          );
        }).toList(),
        onChanged: (val) {
          setState(() {
            _selectedClassId = val;
          });
        },
      ),
    );
  }

  Widget _buildFilterBar() {
    final filters = ['All', 'Good', 'Warning', 'Poor'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: filters.map((f) {
          final isSelected = _statusFilter == f;
          Color color;
          if (f == 'Good') {
            color = Colors.green;
          } else if (f == 'Warning')
            color = Colors.orange;
          else if (f == 'Poor')
            color = Colors.red;
          else
            color = Colors.blue[800]!;
          return ChoiceChip(
            label: Text(f,
                style: TextStyle(color: isSelected ? Colors.white : color)),
            selected: isSelected,
            selectedColor: color,
            backgroundColor: Colors.white,
            onSelected: (_) {
              setState(() => _statusFilter = f);
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: InputDecoration(
          labelText: 'Search students',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(() => _searchQuery = ''),
                )
              : null,
        ),
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
        },
      ),
    );
  }

  Widget _buildStudentAnalyticsCard(dynamic student) {
    final report = _attendanceReport.firstWhere(
      (r) =>
          r['student']['id'] == student['id'] &&
          r['class']['id'] == _selectedClassId,
      orElse: () => null,
    );
    if (report == null) return const SizedBox.shrink();
    final rate = (report['attendance_rate'] ?? 0).toDouble();
    final status = rate >= 75
        ? 'Good'
        : rate >= 50
            ? 'Warning'
            : 'Poor';
    Color statusColor;
    if (status == 'Good') {
      statusColor = Colors.green;
    } else if (status == 'Warning')
      statusColor = Colors.orange;
    else
      statusColor = Colors.red;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.blue[100],
              child: Text(
                student['full_name'] != null && student['full_name'].isNotEmpty
                    ? student['full_name'][0].toUpperCase()
                    : 'S',
                style: TextStyle(
                    color: Colors.blue[800],
                    fontWeight: FontWeight.bold,
                    fontSize: 22),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student['full_name'] ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('ID: ${student['student_id'] ?? ''}',
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  LinearPercentIndicator(
                    percent: rate / 100,
                    lineHeight: 12,
                    barRadius: const Radius.circular(8),
                    progressColor: statusColor,
                    backgroundColor: Colors.grey[300],
                    trailing: Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text('${rate.toStringAsFixed(1)}%',
                          style: TextStyle(
                              color: statusColor, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Chip(
                        label: Text(status),
                        backgroundColor: statusColor.withOpacity(0.15),
                        labelStyle: TextStyle(
                            color: statusColor, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Text('Attended: ${report['sessions_attended']}'),
                      const SizedBox(width: 8),
                      Text('Total: ${report['total_sessions']}'),
                    ],
                  ),
                ],
              ),
            ),
                              IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.blueAccent),
              tooltip: 'Generate Report',
              onPressed: () => _generateStudentReport(student, report),
            ),
          ],
                                      ),
                                    ),
                                  );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[800],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Staff Dashboard',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(widget.staff.name),
              accountEmail:
                  Text(_classes.isNotEmpty ? _classes[0]['subject'] ?? '' : ''),
              currentAccountPicture: CircleAvatar(
                child: Text(widget.staff.name.isNotEmpty
                    ? widget.staff.name[0].toUpperCase()
                    : 'S'),
              ),
              decoration: BoxDecoration(color: Colors.blue[800]),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Attendance Scanner'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ScannerScreen()),
                );
              },
            ),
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
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(
                    child: Text(_errorMessage!,
                        style: const TextStyle(color: Colors.red)))
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      children: [
                        _buildStaffInfo(),
                        const ScannerWidget(),
                        if (_classes.isNotEmpty) _buildClassSelector(),
                        _buildFilterBar(),
                        _buildSearchBar(),
                        ..._filteredStudents
                            .map(_buildStudentAnalyticsCard)
                            .toList(),
                        if (_filteredStudents.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: Text('No students found.')),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
} 
