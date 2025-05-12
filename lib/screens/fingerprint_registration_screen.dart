import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../services/api_service.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class FingerprintRegistrationScreen extends StatefulWidget {
  final String studentId;
  final String studentName;

  const FingerprintRegistrationScreen({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<FingerprintRegistrationScreen> createState() => _FingerprintRegistrationScreenState();
}

class _FingerprintRegistrationScreenState extends State<FingerprintRegistrationScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isLoading = false;
  String _status = 'Ready to scan fingerprint';
  String? _fingerprintId;

  Future<void> _captureFingerprint() async {
    setState(() {
      _isLoading = true;
      _status = 'Scanning fingerprint...';
    });

    try {
      final bool canAuthenticateWithBiometrics = await _localAuth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _localAuth.isDeviceSupported();

      if (!canAuthenticate) {
        throw Exception('Device does not support biometric authentication');
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan your fingerprint to register',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        setState(() => _status = 'Fingerprint captured, storing...');
        
        // Generate fingerprint data (in a real app, this would be actual fingerprint data)
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fingerprintData = timestamp.toString() + DateTime.now().microsecondsSinceEpoch.toString();
        
        // Store fingerprint in the database
        final fingerprintId = await ApiService.storeFingerprint(widget.studentId, fingerprintData);
        
        setState(() {
          _fingerprintId = fingerprintId;
          _status = 'Fingerprint registered successfully!';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fingerprint registered successfully')),
          );
          Navigator.pop(context, fingerprintId);
        }
      } else {
        setState(() => _status = 'Fingerprint scan cancelled');
      }
    } catch (e) {
      setState(() => _status = 'Error: ${e.toString()}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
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
        title: const Text('Register Fingerprint'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fingerprint,
              size: 100,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            Text(
              'Register fingerprint for ${widget.studentName}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              _status,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (_isLoading)
              const SpinKitDoubleBounce(
                color: Colors.blue,
                size: 50.0,
              )
            else
              ElevatedButton.icon(
                onPressed: _captureFingerprint,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Scan Fingerprint'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }
} 