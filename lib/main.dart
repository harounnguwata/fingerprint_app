import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/staff_login_screen.dart';
import 'screens/registration_screen.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/student_screen.dart';
import 'screens/timetable_screen.dart';
import 'controllers/timetable_controller.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'screens/scanner_screen.dart';
import 'screens/fingerprint_registration_screen.dart';
import 'screens/fingerprint_attendance_screen.dart';
import 'models/student.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load .env file
  await dotenv.load(fileName: ".env");
  // Load authentication token from secure storage
  await ApiService.loadAuthToken();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TimetableController()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, child) {
          return MaterialApp(
            title: dotenv.env['APP_NAME'] ?? 'Fingerprint Attendance',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: languageProvider.getValidLocale(),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: languageProvider.supportedLocales,
            initialRoute: '/login',
            routes: {
              // '/': (context) => const AttendanceScreen(),
              '/register': (context) => const RegistrationScreen(),
              '/staff/login': (context) => const StaffLoginScreen(),
              '/login': (context) => const LoginScreen(),
              '/student': (context) => const StudentScreen(),
              '/timetable': (context) => const TimetableScreen(),
              '/scanner': (context) => const ScannerScreen(),
              '/fingerprint-registration': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, String>;
                return FingerprintRegistrationScreen(
                  studentId: args['studentId']!,
                  studentName: args['studentName']!,
                );
              },
              '/fingerprint-attendance': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Student;
                return FingerprintAttendanceScreen(student: args);
              },
            },
          );
        },
      ),
    );
  }
}
