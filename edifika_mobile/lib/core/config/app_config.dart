/// Configuración de entorno de la app.
///
/// Único punto de configuración de la URL base: el **API Gateway** de Edifika.
/// Por defecto apunta al gateway desplegado que usa edifika-frontend.onrender.com.
/// Se cambia sin tocar código:
///
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1`
///
/// - gateway local desde el emulador de Android: `http://10.0.2.2:8080/api/v1`
///   (`10.0.2.2` es el `localhost` de la PC)
/// - celular físico en la misma WiFi: `http://<IP-de-la-PC>:8080/api/v1`
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://edifika-apigateway-6lbr.onrender.com/api/v1',
  );

  /// Llave PÚBLICA de Culqi para tokenizar tarjetas (`pk_test_...`). No se guarda en el repo:
  /// `flutter run --dart-define=CULQI_PUBLIC_KEY=pk_test_...`
  /// Vacía = pasarela simulada (el backend debe correr con `PAYMENT_GATEWAY_PROVIDER=simulated`).
  static const String culqiPublicKey = String.fromEnvironment('CULQI_PUBLIC_KEY');
  static const String culqiTokensUrl = 'https://secure.culqi.com/v2/tokens';

  // El gateway desplegado puede tardar en "despertar" (plan gratuito).
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 90);
}
