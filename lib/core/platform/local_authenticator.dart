import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum AuthOutcome {
  authenticated,

  /// Usuário cancelou ou errou: o dado continua protegido.
  denied,

  /// Aparelho sem biometria nem senha configurada: não há como pedir.
  unavailable,
}

abstract interface class LocalAuthenticator {
  Future<AuthOutcome> authenticate({required String reason});
}

/// Biometria com fallback para PIN, padrão ou senha do aparelho.
final class DeviceLocalAuthenticator implements LocalAuthenticator {
  DeviceLocalAuthenticator([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate({required String reason}) async {
    try {
      if (!await _auth.isDeviceSupported()) return AuthOutcome.unavailable;
      final ok = await _auth.authenticate(localizedReason: reason);
      return ok ? AuthOutcome.authenticated : AuthOutcome.denied;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled => AuthOutcome.unavailable,
        _ => AuthOutcome.denied,
      };
    } on PlatformException {
      return AuthOutcome.denied;
    } on MissingPluginException {
      return AuthOutcome.unavailable;
    }
  }
}
