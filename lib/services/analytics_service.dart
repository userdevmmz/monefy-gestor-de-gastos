import 'package:firebase_analytics/firebase_analytics.dart';

/// Eventos de Analytics. Nunca se envían montos, notas, nombres ni correos.
class AnalyticsService {
  static final FirebaseAnalytics _fa = FirebaseAnalytics.instance;

  static Future<void> inicioSesion() async {
    try {
      await _fa.logLogin(loginMethod: 'correo');
    } catch (_) {}
  }

  static Future<void> registro() async {
    try {
      await _fa.logSignUp(signUpMethod: 'correo');
    } catch (_) {}
  }

  static Future<void> movimientoRegistrado({
    required String tipo,
    required String categoria,
    required String moneda,
    required bool convertido,
  }) async {
    try {
      await _fa.logEvent(name: 'movimiento_registrado', parameters: {
        'tipo': tipo,
        'categoria': categoria,
        'moneda': moneda,
        'convertido': convertido ? 1 : 0,
      });
    } catch (_) {}
  }

  static Future<void> movimientoEliminado() async {
    try {
      await _fa.logEvent(name: 'movimiento_eliminado');
    } catch (_) {}
  }
}