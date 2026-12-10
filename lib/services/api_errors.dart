import 'package:dio/dio.dart';

/// A user-friendly API error.
class ApiException implements Exception {
  ApiException(this.message, {this.retryable = true, this.details});
  final String message;
  final bool retryable;

  /// Raw technical details (shown on the debug screen).
  final String? details;

  @override
  String toString() => message;
}

/// HTTP 429 from a provider.
class RateLimitException extends ApiException {
  RateLimitException(String provider, {this.retryAfter, super.details})
    : super(
        '$provider is rate limiting us (too many requests). '
        'Free tiers allow only a few requests per minute or day.',
      );
  final Duration? retryAfter;
}

/// Converts Dio errors into [ApiException]s with clear messages.
ApiException mapDioError(Object error, String provider, {String? body}) {
  if (error is ApiException) return error;
  if (error is DioException) {
    final status = error.response?.statusCode;
    body ??= _bodyText(error.response?.data);
    if (status == 429) {
      final ra = error.response?.headers.value('retry-after');
      final secs = int.tryParse(ra ?? '');
      return RateLimitException(
        provider,
        retryAfter: secs == null ? null : Duration(seconds: secs),
        details: body,
      );
    }
    if (status == 401 || status == 403) {
      return ApiException(
        '$provider rejected the API key (HTTP $status). Check the key you built the app with.',
        retryable: false,
        details: body,
      );
    }
    if (status == 402) {
      return ApiException(
        '$provider says this needs credits (HTTP 402). The free endpoint may be unavailable right now.',
        retryable: false,
        details: body,
      );
    }
    if (status != null) {
      return ApiException(
        '$provider returned an error (HTTP $status). ${_shortMessage(body)}',
        details: body,
      );
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return ApiException('$provider took too long to answer. Try again.');
      case DioExceptionType.connectionError:
        return ApiException(
          'No internet connection, or $provider is unreachable.',
        );
      case DioExceptionType.cancel:
        return ApiException('Cancelled.', retryable: false);
      default:
        return ApiException('$provider request failed: ${error.message}');
    }
  }
  return ApiException('$provider failed: $error');
}

String _bodyText(Object? data) {
  if (data == null) return '';
  if (data is ResponseBody) return '(streamed body)';
  return data.toString();
}

String _shortMessage(String body) {
  final m = RegExp(r'"message"\s*:\s*"([^"]{1,200})"').firstMatch(body);
  return m?.group(1) ?? '';
}

/// Runs [action], retrying after a delay on rate limits and transient errors.
/// [onWait] is called with a status message before each wait.
Future<T> withRetry<T>(
  Future<T> Function() action, {
  int maxAttempts = 3,
  void Function(String message)? onWait,
}) async {
  var attempt = 0;
  while (true) {
    attempt++;
    try {
      return await action();
    } on ApiException catch (e) {
      if (!e.retryable || attempt >= maxAttempts) rethrow;
      final wait = e is RateLimitException
          ? (e.retryAfter ?? Duration(seconds: 20 * attempt))
          : Duration(seconds: 5 * attempt);
      final capped = wait > const Duration(seconds: 90)
          ? const Duration(seconds: 90)
          : wait;
      onWait?.call(
        e is RateLimitException
            ? 'Rate limited. Retrying in ${capped.inSeconds}s…'
            : 'Hiccup: ${e.message} Retrying in ${capped.inSeconds}s…',
      );
      await Future<void>.delayed(capped);
    }
  }
}
