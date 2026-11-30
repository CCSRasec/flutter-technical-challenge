import 'package:flutter/services.dart';

abstract interface class DeviceSecurity {
  /// `null` quando a plataforma não sabe responder.
  Future<bool?> isDeviceLockEnabled();
}

/// Pergunta ao Android (KeyguardManager, em Kotlin) e ao iOS (LAContext, em
/// Swift) se o aparelho tem bloqueio de tela.
final class MethodChannelDeviceSecurity implements DeviceSecurity {
  const MethodChannelDeviceSecurity();

  static const channel = MethodChannel(
    'br.com.desafio.extrato/device_security',
  );

  @override
  Future<bool?> isDeviceLockEnabled() async {
    try {
      return await channel.invokeMethod<bool>('isDeviceSecure');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
