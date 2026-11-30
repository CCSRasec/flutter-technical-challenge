import '../result/result.dart';
import 'network_exception.dart';

/// Fronteira entre exceção de transporte e `Failure`: nada cru passa daqui.
Future<Result<T>> guardRemote<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on NetworkException catch (e) {
    return Err(switch (e) {
      NoConnectionException() => const NoConnectionFailure(),
      RateLimitException(:final retryAfter) => RateLimitFailure(
        retryAfter: retryAfter,
      ),
      HttpStatusException(:final statusCode) => ServerFailure(statusCode),
    });
  } on FormatException catch (e) {
    return Err(InvalidDataFailure(e.message));
  } on Exception catch (e) {
    return Err(UnexpectedFailure(e));
  }
}
