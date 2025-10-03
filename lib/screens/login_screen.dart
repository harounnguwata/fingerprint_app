import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'staff_dashboard_screen.dart';
import '../models/staff.dart';
// import 'student_screen.dart'; // To be created
import 'dart:math';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await ApiService.auth(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      final role = response['role'] ?? response['user']?['role'];
      if (role == 'student') {
        // Store valuable student data as needed (e.g. in Provider, Hive, etc.)
        // For now, pass as argument
        Navigator.pushReplacementNamed(
          context,
          '/student',
          arguments: response,
        );
      } else if (role == 'staff') {
        final staff =
            Staff.fromJson(response['user']..['token'] = response['token']);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => StaffDashboardScreen(staff: staff)),
        );
      } else {
        setState(() {
          _errorMessage = 'Unknown role: $role';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _createDemoStudent() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final rand = Random().nextInt(9999).toString().padLeft(4, '0');
      final name = 'student$rand';
      final fullName = 'Demo Student $rand';
      final email = 'student$rand@example.com';
      final password = 'Passw0rd!$rand';
      final studentId = 'S$now';

      await ApiService.registerStudent(
          name, email, studentId, fullName, password);

      if (!mounted) return;

      _emailController.text = email;
      _passwordController.text = password;

      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Demo Student Created'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Use these credentials to log in:'),
              const SizedBox(height: 8),
              Text('Email: $email'),
              Text('Password: $password'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            )
          ],
        ),
      );

      await _login();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  hintText: 'Enter your email address',
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter email address';
                  }
                  if (!value.contains('@')) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter password' : null,
              ),
              const SizedBox(height: 24),
              if (_errorMessage != null)
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ElevatedButton(
                onPressed: _isLoading ? null : _login,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Login'),
              ),
              // const SizedBox(height: 12),
              // TextButton(
              //   onPressed: _isLoading ? null : _createDemoStudent,
              //   child: const Text('Create demo student'),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
