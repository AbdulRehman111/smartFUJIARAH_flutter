import 'package:dio/dio.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/network/token_service.dart';

/// Converts transport and response failures into safe, localized UI messages.
///
/// Raw server payloads and exception text are deliberately never shown to users.
class ApiFailureMessage {
  ApiFailureMessage._();

  static String forError(Object error, {String languageCode = 'en'}) {
    if (error is DioException && error.error is TokenRefreshFailure) {
      return Translations.get('login.refreshFailed', languageCode);
    }

    final key = switch (error) {
      DioException(:final response, :final type) => _dioMessageKey(
        type,
        response?.statusCode,
      ),
      FormatException() => 'common.unexpectedError',
      _ => 'common.unexpectedError',
    };

    return Translations.get(key, languageCode);
  }

  static String forStatusCode(int? statusCode, {String languageCode = 'en'}) {
    final key = switch (statusCode) {
      401 || 419 => 'login.sessionExpired',
      408 => 'common.offlineMessage',
      _ => 'common.unexpectedError',
    };

    return Translations.get(key, languageCode);
  }

  static String _dioMessageKey(DioExceptionType type, int? statusCode) {
    if (statusCode == 401 || statusCode == 419) {
      return 'login.sessionExpired';
    }

    return switch (type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => 'common.offlineMessage',
      DioExceptionType.connectionError => 'common.noInternet',
      _ => 'common.unexpectedError',
    };
  }
}
