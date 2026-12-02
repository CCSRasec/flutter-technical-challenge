import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/formatting/app_formatters.dart';
import '../core/network/connectivity.dart';
import '../core/platform/device_security.dart';
import '../core/platform/local_authenticator.dart';
import '../core/preferences/user_preferences.dart';
import '../core/security/cache_cipher.dart';
import '../core/time/local_calendar.dart';
import '../features/crypto/data/datasources/coingecko_remote_data_source.dart';
import '../features/crypto/data/demo_wallet.dart';
import '../features/crypto/data/repositories/crypto_repository_impl.dart';
import '../features/crypto/domain/repositories/crypto_repository.dart';
import '../features/transactions/data/datasources/simulated_transaction_backend.dart';
import '../features/transactions/data/datasources/transaction_local_data_source.dart';
import '../features/transactions/data/repositories/transaction_repository_impl.dart';
import '../features/transactions/domain/repositories/transaction_repository.dart';
import 'app_config.dart';

/// Composition root: o único lugar que conhece as implementações concretas.
/// O resto do app só vê as abstrações.
final class AppDependencies {
  const AppDependencies({
    required this.transactionRepository,
    required this.cryptoRepository,
    required this.preferences,
    required this.calendar,
    required this.now,
    this.deviceSecurity,
    this.authenticator,
  });

  static Future<AppDependencies> production(AppConfig config) async {
    DateTime now() => DateTime.now().toUtc();
    final prefs = await SharedPreferences.getInstance();

    return AppDependencies(
      transactionRepository: TransactionRepositoryImpl(
        remote: SimulatedTransactionBackend(
          referenceDate: now(),
          failureRate: config.backendFailureRate,
          isOnline: const SocketConnectivity().isOnline,
        ),
        local: SharedPreferencesTransactionCache(
          prefs,
          AesGcmCacheCipher(const SecureStorageKeyStore()),
        ),
        now: now,
      ),
      cryptoRepository: config.hasCoinGeckoKey
          ? CryptoRepositoryImpl(
              remote: HttpCoinGeckoDataSource(
                client: http.Client(),
                apiKey: config.coinGeckoApiKey,
              ),
              holdings: demoWallet,
              now: now,
            )
          : const UnavailableCryptoRepository(),
      preferences: SharedPreferencesUserPreferences(prefs),
      calendar: const DeviceCalendar(),
      now: now,
      deviceSecurity: const MethodChannelDeviceSecurity(),
      authenticator: DeviceLocalAuthenticator(),
    );
  }

  final TransactionRepository transactionRepository;
  final CryptoRepository cryptoRepository;
  final UserPreferences preferences;
  final LocalCalendar calendar;
  final DateTime Function() now;
  final DeviceSecurity? deviceSecurity;
  final LocalAuthenticator? authenticator;

  AppFormatters get formatters => AppFormatters(calendar);
}
