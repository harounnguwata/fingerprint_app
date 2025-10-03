import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

class FingerprintService {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  /// Check if biometric authentication is available on the device
  static Future<bool> isBiometricAvailable() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return isAvailable && isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  /// Get available biometric types on the device
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  /// Authenticate using biometric (fingerprint, face, etc.)
  static Future<bool> authenticate({
    required String reason,
    bool biometricOnly = true,
  }) async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          stickyAuth: true,
        ),
      );
      return authenticated;
    } on PlatformException catch (e) {
      // Handle platform-specific errors
      switch (e.code) {
        case 'NotAvailable':
          throw Exception('Biometric authentication is not available');
        case 'NotEnrolled':
          throw Exception('No biometrics enrolled on this device');
        case 'LockedOut':
          throw Exception('Biometric authentication is locked out');
        case 'PermanentlyLockedOut':
          throw Exception('Biometric authentication is permanently locked out');
        default:
          throw Exception('Biometric authentication failed: ${e.message}');
      }
    } catch (e) {
      throw Exception('Biometric authentication error: $e');
    }
  }

  /// Generate a unique fingerprint identifier for this session
  static String generateFingerprintData(String studentId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecondsSinceEpoch;
    return '${studentId}_${timestamp}_${random.toString().substring(0, 8)}';
  }

  /// Check if device has fingerprint capability
  static Future<bool> hasFingerprint() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.fingerprint);
    } catch (e) {
      return false;
    }
  }

  /// Check if device has face recognition capability
  static Future<bool> hasFaceRecognition() async {
    try {
      final biometrics = await getAvailableBiometrics();
      return biometrics.contains(BiometricType.face);
    } catch (e) {
      return false;
    }
  }

  /// Get human-readable biometric type names
  static String getBiometricTypeName(BiometricType type) {
    switch (type) {
      case BiometricType.fingerprint:
        return 'Fingerprint';
      case BiometricType.face:
        return 'Face Recognition';
      case BiometricType.iris:
        return 'Iris';
      case BiometricType.strong:
        return 'Strong Biometric';
      case BiometricType.weak:
        return 'Weak Biometric';
    }
  }

  /// Get all available biometric type names
  static Future<List<String>> getAvailableBiometricNames() async {
    final biometrics = await getAvailableBiometrics();
    return biometrics.map(getBiometricTypeName).toList();
  }

  /// Check if the device is ready for biometric authentication
  static Future<Map<String, dynamic>> getBiometricStatus() async {
    try {
      final isAvailable = await isBiometricAvailable();
      final biometrics = await getAvailableBiometrics();
      final biometricNames = await getAvailableBiometricNames();

      return {
        'isAvailable': isAvailable,
        'biometrics': biometrics,
        'biometricNames': biometricNames,
        'hasFingerprint': biometrics.contains(BiometricType.fingerprint),
        'hasFaceRecognition': biometrics.contains(BiometricType.face),
      };
    } catch (e) {
      return {
        'isAvailable': false,
        'biometrics': <BiometricType>[],
        'biometricNames': <String>[],
        'hasFingerprint': false,
        'hasFaceRecognition': false,
        'error': e.toString(),
      };
    }
  }
}
