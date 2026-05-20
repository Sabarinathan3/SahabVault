import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class BiometricAuthService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isBiometricAvailable() async {
    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
      return canAuthenticate;
    } on PlatformException catch (e) {
      debugPrint('Error checking biometrics: $e');
      return false;
    }
  }

  Future<bool> authenticate() async {
    try {
      // Stripped down to the absolute minimum parameters to find a common ground
      // across different plugin versions.
      return await _auth.authenticate(
        localizedReason: 'Please authenticate to access Sahab Vault',
      );
    } on PlatformException catch (e) {
      debugPrint('Error using biometrics: $e');
      return false;
    }
  }
}
