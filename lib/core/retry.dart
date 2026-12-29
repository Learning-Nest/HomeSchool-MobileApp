import 'package:homeschooling/core/api_exception.dart';

/// How long to wait before the one automatic second try.
const Duration kRetryDelay = Duration(seconds: 2);

/// True for failures that often pass on their own: no answer at all, or the server still waking up.
bool isWorthRetrying(ApiException e) => e.isNetwork || (e.status ?? 0) >= 500;

/// Runs [call] and, if it fails in a way that often passes on its own, waits [delay] and runs it once more. The
/// second failure is thrown to the caller. Only for calls that are safe to repeat.
Future<T> retryOnce<T>(Future<T> Function() call, {Duration delay = kRetryDelay}) async {
  try {
    return await call();
  } on ApiException catch (e) {
    if (!isWorthRetrying(e)) rethrow;
    await Future<void>.delayed(delay);
    return call();
  }
}
