import 'package:extrato_financeiro/core/platform/device_security.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void responder(Future<Object?>? Function(MethodCall call)? handler) {
    messenger.setMockMethodCallHandler(
      MethodChannelDeviceSecurity.channel,
      handler,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        MethodChannelDeviceSecurity.channel,
        null,
      ),
    );
  }

  test('chama isDeviceSecure e devolve a resposta nativa', () async {
    final chamadas = <String>[];
    responder((call) async {
      chamadas.add(call.method);
      return false;
    });

    expect(
      await const MethodChannelDeviceSecurity().isDeviceLockEnabled(),
      isFalse,
    );
    expect(chamadas, ['isDeviceSecure']);
  });

  test('erro nativo vira null, sem quebrar o app', () async {
    responder((_) async => throw PlatformException(code: 'x'));

    expect(
      await const MethodChannelDeviceSecurity().isDeviceLockEnabled(),
      isNull,
    );
  });

  test('plataforma sem implementação vira null', () async {
    expect(
      await const MethodChannelDeviceSecurity().isDeviceLockEnabled(),
      isNull,
    );
  });
}
