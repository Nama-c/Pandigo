import 'dart:io';

import 'package:local_auth/local_auth.dart';

import '../domain/security_repository.dart';

/// Biométrie et code de l'appareil par `local_auth` (ADR-0012).
final class LocalDeviceAuth implements DeviceAuth {
  LocalDeviceAuth([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<DeviceSecurity> capabilities() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final types = await _auth.getAvailableBiometrics();
      BiometricKind? kind;
      if (types.isNotEmpty) {
        // iOS distingue Face ID et Touch ID ; Android ne donne souvent que
        // « forte » ou « faible » : l'empreinte, libellé de la spécification
        // (§3.16, Q-21).
        kind = Platform.isIOS && types.contains(BiometricType.face)
            ? BiometricKind.face
            : BiometricKind.fingerprint;
      }
      return (biometric: kind, deviceSecure: supported);
    } on Object {
      return (biometric: null, deviceSecure: false);
    }
  }

  @override
  Future<bool> authenticateBiometric(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    }
  }

  @override
  Future<DeviceAuthResult> authenticateDevice(String reason) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return ok ? DeviceAuthResult.success : DeviceAuthResult.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricHardware =>
          DeviceAuthResult.unavailable,
        _ => DeviceAuthResult.failed,
      };
    }
  }
}
