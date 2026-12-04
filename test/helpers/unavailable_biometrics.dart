import 'package:local_auth/local_auth.dart';

/// Keeps tests independent of native biometric services and hardware.
class UnavailableBiometrics extends LocalAuthentication {
  @override
  Future<bool> get canCheckBiometrics async => false;

  @override
  Future<bool> isDeviceSupported() async => false;
}
