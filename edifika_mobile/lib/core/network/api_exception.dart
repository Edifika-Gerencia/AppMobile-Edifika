import 'package:dio/dio.dart';

enum ApiErrorKind { network, timeout, unauthorized, notFound, conflict, badRequest, server, unknown }

/// Error de API normalizado para las capas superiores (los cubits nunca ven
/// un [DioException]).
class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.statusCode, this.data});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  /// Cuerpo JSON de la respuesta de error, si lo hubo (p. ej. `{code, overdueAmount}`).
  final Map<String, dynamic>? data;

  /// Código de negocio que envía el backend (p. ej. `DEBT_PENDING`).
  String? get code => data?['code'] as String?;

  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(ApiErrorKind.timeout, 'El servidor tardó demasiado en responder.');
      case DioExceptionType.connectionError:
        return const ApiException(ApiErrorKind.network, 'No se pudo conectar con el servidor.');
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        final message = _serverMessage(error.response?.data) ?? _defaultMessage(status);
        final body = error.response?.data;
        return ApiException(_kindFor(status), message,
            statusCode: status, data: body is Map<String, dynamic> ? body : null);
      default:
        return const ApiException(ApiErrorKind.unknown, 'Ocurrió un error inesperado.');
    }
  }

  /// Los microservicios responden `{ "message": "..." }` o, en IAM, el texto plano del error.
  /// Se ignoran páginas HTML (p. ej. errores del proxy de Render).
  static String? _serverMessage(Object? data) {
    if (data is Map && data['message'] is String && (data['message'] as String).trim().isNotEmpty) {
      return data['message'] as String;
    }
    if (data is String) {
      final text = data.trim();
      if (text.isNotEmpty && text.length <= 300 && !text.startsWith('<')) return text;
    }
    return null;
  }

  static ApiErrorKind _kindFor(int status) => switch (status) {
        400 => ApiErrorKind.badRequest,
        401 || 403 => ApiErrorKind.unauthorized,
        404 => ApiErrorKind.notFound,
        409 => ApiErrorKind.conflict,
        >= 500 => ApiErrorKind.server,
        _ => ApiErrorKind.unknown,
      };

  static String _defaultMessage(int status) => switch (status) {
        401 || 403 => 'Tu sesión expiró. Inicia sesión nuevamente.',
        404 => 'No se encontró el recurso solicitado.',
        >= 500 => 'El servidor tuvo un problema. Inténtalo más tarde.',
        _ => 'No se pudo completar la solicitud.',
      };

  @override
  String toString() => 'ApiException($kind, $statusCode): $message';
}
