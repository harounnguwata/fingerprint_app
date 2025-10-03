import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/fingerprint_data.dart';

class FingerprintRegistrationScreen extends StatefulWidget {
  final String studentId;
  final String studentName;
  const FingerprintRegistrationScreen({Key? key, required this.studentId, required this.studentName}) : super(key: key);

  @override
  State<FingerprintRegistrationScreen> createState() => _FingerprintRegistrationScreenState();
}

class _FingerprintRegistrationScreenState extends State<FingerprintRegistrationScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isLoading = false;
  bool _isCheckingBiometrics = true;
  List<BiometricType> _availableBiometrics = [];
  List<FingerprintData> _registeredFingerprints = [];
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
    _loadRegisteredFingerprints();
  }

  Future<void> _checkBiometrics() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      
      if (!isAvailable || !isDeviceSupported) {
        setState(() {
          _errorMessage = 'Biometric authentication is not available on this device';
          _isCheckingBiometrics = false;
        });
        return;
      }

      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      setState(() {
        _availableBiometrics = availableBiometrics;
        _isCheckingBiometrics = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error checking biometric availability: $e';
        _isCheckingBiometrics = false;
      });
    }
  }

  Future<void> _loadRegisteredFingerprints() async {
    try {
      final response = await ApiService.getStudentFingerprints(widget.studentId);
      setState(() {
        _registeredFingerprints = (response['fingerprints'] as List<dynamic>)
            .map((fp) => FingerprintData.fromJson(fp))
            .toList();
      });
    } catch (e) {
      // Silently handle error - fingerprints might not exist yet
      setState(() {
        _registeredFingerprints = [];
      });
    }
  }

  Future<void> _registerFingerprint() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // Authenticate with biometric
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Register your fingerprint for attendance',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!authenticated) {
        setState(() {
          _errorMessage = 'Biometric authentication failed';
          _isLoading = false;
        });
        return;
      }

      // Generate a unique fingerprint identifier
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fingerprintData = '${widget.studentId}_${timestamp}_${_generateRandomString()}';

      // Store fingerprint on server
      await ApiService.storeFingerprint(widget.studentId, fingerprintData);

      setState(() {
        _successMessage = 'Fingerprint registered successfully!';
        _isLoading = false;
      });

      // Reload registered fingerprints
      await _loadRegisteredFingerprints();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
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

  Future<void> _deleteFingerprint(String fingerprintId) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ApiService.deleteFingerprint(fingerprintId);
      setState(() {
        _successMessage = 'Fingerprint deleted successfully';
        _isLoading = false;
      });

      // Reload registered fingerprints
      await _loadRegisteredFingerprints();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Widget _buildBiometricStatus() {
    if (_isCheckingBiometrics) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Checking biometric availability...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Card(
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
      );
    }

    return Card(
      color: Colors.green[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.fingerprint, color: Colors.green[700]),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Biometric Authentication Available',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                  Text(
                    'Available: ${_availableBiometrics.map((b) => b.name).join(", ")}',
                    style: TextStyle(color: Colors.green[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegistrationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Register New Fingerprint',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Register your fingerprint to enable quick attendance marking. You can register multiple fingerprints for convenience.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _registerFingerprint,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.fingerprint),
                label: Text(_isLoading ? 'Registering...' : 'Register Fingerprint'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[800],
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

  Widget _buildRegisteredFingerprints() {
    if (_registeredFingerprints.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.fingerprint,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No Fingerprints Registered',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Register your first fingerprint to enable biometric attendance',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Registered Fingerprints',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ..._registeredFingerprints.map((fingerprint) => _buildFingerprintItem(fingerprint)),
          ],
        ),
      ),
    );
  }

  Widget _buildFingerprintItem(FingerprintData fingerprint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.blue[100],
            child: Icon(
              Icons.fingerprint,
              color: Colors.blue[800],
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fingerprint ${fingerprint.id.substring(0, 8)}...',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Registered: ${DateFormat.yMMMd().add_Hm().format(fingerprint.createdAt)}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete, color: Colors.red[600]),
            onPressed: () => _showDeleteConfirmation(fingerprint),
            tooltip: 'Delete fingerprint',
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(FingerprintData fingerprint) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Fingerprint'),
        content: const Text('Are you sure you want to delete this fingerprint?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteFingerprint(fingerprint.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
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
        title: const Text(
          'Fingerprint Registration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBiometricStatus(),
              const SizedBox(height: 20),
              _buildRegistrationCard(),
              const SizedBox(height: 20),
              _buildRegisteredFingerprints(),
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
    );
  }
}