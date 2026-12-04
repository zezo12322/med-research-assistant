import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/storage/credential_store.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthState {
  final bool isAuthenticated;
  final bool hasPinSet;
  final bool isBiometricAvailable;
  final bool isInitialized; // Track if initialization is complete
  final bool storageUnavailable;

  AuthState({
    this.isAuthenticated = false,
    this.hasPinSet = false,
    this.isBiometricAvailable = false,
    this.isInitialized = false,
    this.storageUnavailable = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? hasPinSet,
    bool? isBiometricAvailable,
    bool? isInitialized,
    bool? storageUnavailable,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      hasPinSet: hasPinSet ?? this.hasPinSet,
      isBiometricAvailable: isBiometricAvailable ?? this.isBiometricAvailable,
      isInitialized: isInitialized ?? this.isInitialized,
      storageUnavailable: storageUnavailable ?? this.storageUnavailable,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    LocalAuthentication? localAuth,
    Future<bool> Function(String)? savePin,
    CredentialStore? storage,
  })  : _localAuth = localAuth ?? LocalAuthentication(),
        _storage = storage ?? SecureStorageService.instance,
        _savePin =
            savePin ?? (storage ?? SecureStorageService.instance).savePin,
        super(AuthState()) {
    _init();
  }

  final LocalAuthentication _localAuth;
  final Future<bool> Function(String) _savePin;
  final CredentialStore _storage;

  Future<void> _init() async {
    try {
      final hasPin = await _checkIfPinExists();
      final hasBiometric = await _checkBiometric();

      state = state.copyWith(
        hasPinSet: hasPin,
        isBiometricAvailable: hasBiometric,
        isInitialized: true, // Mark as initialized
        storageUnavailable: false,
      );
    } catch (e) {
      state = state.copyWith(
          isInitialized: true,
          storageUnavailable: true,
          isAuthenticated: false);
    }
  }

  Future<bool> _checkIfPinExists() => _storage.hasPin();

  Future<void> retryStorage() async {
    state = state.copyWith(isInitialized: false);
    await _init();
  }

  Future<bool> _checkBiometric() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  Future<bool> setPin(String pin) async {
    try {
      // Overwrite only after encryption succeeds; preserve the existing PIN if
      // preparing or writing the replacement fails.
      final saved = await _savePin(pin);

      if (saved) {
        // Verify it was saved by reading it back
        final readBack = await _storage.readPin();

        if (readBack == pin) {
          state = state.copyWith(hasPinSet: true);
          return true;
        }
      }

      return false;
    } catch (e) {
      state = state.copyWith(storageUnavailable: true, isAuthenticated: false);
      return false;
    }
  }

  Future<bool> verifyPin(String pin) async {
    try {
      final storedPin = await _storage.readPin();

      if (storedPin == null) {
        return false;
      }

      if (storedPin == pin) {
        state = state.copyWith(isAuthenticated: true);
        return true;
      }

      return false;
    } catch (e) {
      state = state.copyWith(storageUnavailable: true, isAuthenticated: false);
      return false;
    }
  }

  Future<bool> authenticateWithBiometric() async {
    if (state.storageUnavailable ||
        !state.hasPinSet ||
        !await _storage.isBiometricEnabled()) {
      return false;
    }
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access medical research data',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (authenticated) {
        state = state.copyWith(isAuthenticated: true);
      }

      return authenticated;
    } catch (e) {
      return false;
    }
  }

  void logout() {
    state = state.copyWith(isAuthenticated: false);
  }

  Future<bool> changePin(String oldPin, String newPin) async {
    // Verify old PIN without changing auth state
    final storedPin = await _storage.readPin();
    if (storedPin == oldPin) {
      return await setPin(newPin);
    }
    return false;
  }

  Future<void> resetPin() async {
    await _storage.deletePin();
    state = state.copyWith(hasPinSet: false, isAuthenticated: false);
  }

  Future<bool> isBiometricEnabled() async {
    return await _storage.isBiometricEnabled();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.setBiometricEnabled(enabled);
  }
}
