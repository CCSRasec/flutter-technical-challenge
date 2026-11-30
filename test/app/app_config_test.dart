import 'package:extrato_financeiro/app/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const _firebase = FirebaseSettings(
  projectId: 'projeto',
  messagingSenderId: '123',
  androidApiKey: 'chave-android',
  androidAppIdProd: '1:123:android:prod',
  androidAppIdDev: '1:123:android:dev',
  iosApiKey: 'chave-ios',
  iosAppId: '1:123:ios:app',
  iosBundleId: 'br.com.exemplo',
);

void main() {
  test('sem dart-define: sem chave, sem falhas simuladas, flavor dev', () {
    final config = AppConfig.fromEnvironment();

    expect(config.hasCoinGeckoKey, isFalse);
    expect(config.backendFailureRate, 0);
    expect(config.flavor, AppFlavor.dev);
    expect(config.firebaseOptions(TargetPlatform.android), isNull);
  });

  test('chave em branco conta como ausente', () {
    expect(const AppConfig(coinGeckoApiKey: '').hasCoinGeckoKey, isFalse);
    expect(const AppConfig(coinGeckoApiKey: 'abc').hasCoinGeckoKey, isTrue);
  });

  test('flavor: só "prod" explícito é prod; o resto cai em dev', () {
    expect(AppFlavor.parse('prod'), AppFlavor.prod);
    expect(AppFlavor.parse(' PROD '), AppFlavor.prod);
    expect(AppFlavor.parse('dev'), AppFlavor.dev);
    expect(AppFlavor.parse('staging'), AppFlavor.dev);
    expect(AppFlavor.parse(null), AppFlavor.dev);
  });

  group('Firebase por plataforma e flavor', () {
    test('Android prod e dev usam apps diferentes', () {
      final prod = _firebase.optionsFor(
        TargetPlatform.android,
        AppFlavor.prod,
      )!;
      final dev = _firebase.optionsFor(TargetPlatform.android, AppFlavor.dev)!;

      expect(prod.appId, '1:123:android:prod');
      expect(dev.appId, '1:123:android:dev');
      expect(prod.apiKey, 'chave-android');
      expect(prod.iosBundleId, isNull);
    });

    test('iOS usa a chave e o bundle do iOS', () {
      final ios = _firebase.optionsFor(TargetPlatform.iOS, AppFlavor.prod)!;

      expect(ios.apiKey, 'chave-ios');
      expect(ios.appId, '1:123:ios:app');
      expect(ios.iosBundleId, 'br.com.exemplo');
      expect(ios.projectId, 'projeto');
      expect(ios.messagingSenderId, '123');
    });

    test('falta um campo da plataforma: sem Firebase', () {
      const semDev = FirebaseSettings(
        projectId: 'projeto',
        messagingSenderId: '123',
        androidApiKey: 'chave-android',
        androidAppIdProd: '1:123:android:prod',
      );

      expect(semDev.optionsFor(TargetPlatform.android, AppFlavor.dev), isNull);
      expect(
        semDev.optionsFor(TargetPlatform.android, AppFlavor.prod),
        isNotNull,
      );
      expect(semDev.optionsFor(TargetPlatform.iOS, AppFlavor.prod), isNull);
    });

    test('plataforma sem suporte: sem Firebase', () {
      expect(
        _firebase.optionsFor(TargetPlatform.macOS, AppFlavor.prod),
        isNull,
      );
    });
  });
}
