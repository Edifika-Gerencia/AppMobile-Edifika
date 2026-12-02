import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Igual que el transformer por defecto, pero tolera cuerpos que dicen ser JSON y no lo son.
///
/// Algunos microservicios (p. ej. IAM en `sign-in`) responden errores como texto plano
/// ("Usuario con email … no encontrado") con `Content-Type: application/json`. El
/// transformer de Dio falla al decodificarlos y el error real se pierde; aquí se
/// devuelve el texto para que [ApiException] pueda mostrarlo.
class LenientJsonTransformer extends Transformer {
  @override
  Future<String> transformRequest(RequestOptions options) =>
      Future.value(Transformer.defaultTransformRequest(options, jsonEncode));

  @override
  Future<dynamic> transformResponse(RequestOptions options, ResponseBody responseBody) async {
    final type = options.responseType;
    if (type == ResponseType.stream) return responseBody;
    final builder = BytesBuilder(copy: false);
    await for (final chunk in responseBody.stream) {
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    if (type == ResponseType.bytes) return bytes;

    final text = utf8.decode(bytes, allowMalformed: true);
    final isJson = Transformer.isJsonMimeType(responseBody.headers[Headers.contentTypeHeader]?.first);
    if (!isJson || type != ResponseType.json || text.trim().isEmpty) {
      return isJson && text.trim().isEmpty ? null : text;
    }
    try {
      return jsonDecode(text);
    } on FormatException {
      return text;
    }
  }
}
