import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/staff_login_screen.dart';
import 'screens/attendance_screen.dart';
import 'screens/registration_screen.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/student_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load .env file
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: dotenv.env['APP_NAME'] ?? 'Fingerprint Attendance',
      theme: AppTheme.lightTheme,
      initialRoute: '/login',
      routes: {
        // '/': (context) => const AttendanceScreen(),
        '/register': (context) => const RegistrationScreen(),
        '/staff/login': (context) => const StaffLoginScreen(),
        '/login': (context) => const LoginScreen(),
        '/student': (context) => const StudentScreen(),
      },
    );
  }
}
