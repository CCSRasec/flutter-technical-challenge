import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

enum AppFlavor {
  dev,
  prod;

  /// Sem flavor reconhecido cai em dev: melhor não sujar os dados de prod.
  static AppFlavor parse(String? raw) =>
      raw?.trim().toLowerCase() == 'prod' ? prod : dev;
}

/// Configuração vinda de `--dart-define-from-file=env.json`.
///
/// `dart-define` não é cofre: o valor fica no binário. Serve para manter a
/// chave fora do Git, não para escondê-la de quem tem o APK.
final class AppConfig {
  const AppConfig({
    required this.coinGeckoApiKey,
    this.backendFailureRate = 0,
    this.flavor = AppFlavor.dev,
    this.firebase,
  });

  factory AppConfig.fromEnvironment() => AppConfig(
    coinGeckoApiKey: const String.fromEnvironment('COINGECKO_API_KEY').trim(),
    backendFailureRate: _rate(
      const String.fromEnvironment('BACKEND_FAILURE_RATE'),
    ),
    // `--flavor` no Android; no iOS (sem schemes) vale o APP_FLAVOR do env.
    flavor: AppFlavor.parse(
      appFlavor ?? const String.fromEnvironment('APP_FLAVOR'),
    ),
    firebase: const FirebaseSettings(
      projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
      messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
      androidApiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
      androidAppIdProd: String.fromEnvironment('FIREBASE_ANDROID_APP_ID_PROD'),
      androidAppIdDev: String.fromEnvironment('FIREBASE_ANDROID_APP_ID_DEV'),
      iosApiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
      iosAppId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
      iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
    ),
  );

  final String coinGeckoApiKey;

  /// Chance de o backend simulado falhar, para demonstrar retry e cache.
  final double backendFailureRate;

  final AppFlavor flavor;
  final FirebaseSettings? firebase;

  bool get hasCoinGeckoKey => coinGeckoApiKey.isNotEmpty;

  FirebaseOptions? firebaseOptions(TargetPlatform platform) =>
      firebase?.optionsFor(platform, flavor);

  static double _rate(String raw) =>
      (double.tryParse(raw) ?? 0).clamp(0, 1).toDouble();
}

/// Identificadores públicos do app no Firebase (não são segredo: o acesso é
/// controlado no console). Ficam fora do Git pelo mesmo motivo das demais
/// chaves e são trocados por flavor sem recompilar o código nativo.
final class FirebaseSettings {
  const FirebaseSettings({
    required this.projectId,
    required this.messagingSenderId,
    this.androidApiKey = '',
    this.androidAppIdProd = '',
    this.androidAppIdDev = '',
    this.iosApiKey = '',
    this.iosAppId = '',
    this.iosBundleId = '',
  });

  final String projectId;
  final String messagingSenderId;
  final String androidApiKey;
  final String androidAppIdProd;
  final String androidAppIdDev;
  final String iosApiKey;
  final String iosAppId;
  final String iosBundleId;

  /// `null` quando falta algo para esta plataforma: o app segue sem Firebase.
  FirebaseOptions? optionsFor(TargetPlatform platform, AppFlavor flavor) {
    final (apiKey, appId, bundleId) = switch (platform) {
      TargetPlatform.android => (
        androidApiKey,
        flavor == AppFlavor.prod ? androidAppIdProd : androidAppIdDev,
        null,
      ),
      TargetPlatform.iOS => (iosApiKey, iosAppId, iosBundleId),
      _ => ('', '', null),
    };
    final required = [apiKey, appId, projectId, messagingSenderId];
    if (required.any((value) => value.trim().isEmpty)) return null;
    return FirebaseOptions(
      apiKey: apiKey.trim(),
      appId: appId.trim(),
      messagingSenderId: messagingSenderId.trim(),
      projectId: projectId.trim(),
      iosBundleId: bundleId?.trim(),
    );
  }
}
