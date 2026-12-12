import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ConversionException implements Exception {
  final String mensaje;
  ConversionException(this.mensaje);
}

class Cotizacion {
  final String de;
  final String a;
  final double tasa;
  final DateTime fecha;
  final String fuente;
  final bool esRespaldo; // true = no es una tasa en vivo
  const Cotizacion(this.de, this.a, this.tasa, this.fecha, this.fuente, this.esRespaldo);
}

class ConversionService {
  static const _espera = Duration(seconds: 6);
  static const _vigencia = Duration(hours: 6);
  static final Map<String, Cotizacion> _cache = {};

  /// Tasas APROXIMADAS por 1 USD, solo para cuando no hay internet.
  static const Map<String, double> _respaldoUsd = {
    'USD': 1,
    'MXN': 18.5,
    'EUR': 0.92,
    'GBP': 0.79,
    'COP': 4000,
    'ARS': 1000,
    'CLP': 950,
    'PEN': 3.75,
    'BRL': 5.5,
    'UYU': 40,
  };

  static Future<Cotizacion> obtenerTasa(String de, String a) async {
    de = de.toUpperCase();
    a = a.toUpperCase();
    final ahora = DateTime.now();
    if (de == a) return Cotizacion(de, a, 1, ahora, 'Misma moneda', false);

    final clave = '$de>$a';
    final guardada = _cache[clave];
    if (guardada != null && ahora.difference(guardada.fecha) < _vigencia) return guardada;

    for (final intento in [_frankfurter, _currencyApi]) {
      try {
        final r = await intento(de, a).timeout(_espera);
        if (r != null) {
          _cache[clave] = r;
          return r;
        }
      } catch (_) {
        // sin internet o fallo de la API: probamos la siguiente
      }
    }

    if (guardada != null) {
      return Cotizacion(de, a, guardada.tasa, guardada.fecha, 'Última tasa guardada', true);
    }
    final x = _respaldoUsd[de];
    final y = _respaldoUsd[a];
    if (x == null || y == null) {
      throw ConversionException('No hay conexión y no tengo una tasa guardada para $de → $a.');
    }
    return Cotizacion(de, a, y / x, ahora, 'Tasa aproximada', true);
  }

  static Future<Cotizacion?> _frankfurter(String de, String a) async {
    final uri = Uri.https('api.frankfurter.dev', '/v1/latest', {'base': de, 'symbols': a});
    final res = await http.get(uri);
    if (res.statusCode != 200) return null; // moneda no soportada
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final t = (j['rates'] as Map?)?[a];
    if (t is! num) return null;
    return Cotizacion(de, a, t.toDouble(), DateTime.tryParse('${j['date']}') ?? DateTime.now(),
        'Frankfurter', false);
  }

  static Future<Cotizacion?> _currencyApi(String de, String a) async {
    final base = de.toLowerCase();
    final destino = a.toLowerCase();
    final urls = [
      'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/$base.json',
      'https://latest.currency-api.pages.dev/v1/currencies/$base.json',
    ];
    for (final u in urls) {
      try {
        final res = await http.get(Uri.parse(u)).timeout(_espera);
        if (res.statusCode != 200) continue;
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        final t = (j[base] as Map?)?[destino];
        if (t is num) {
          return Cotizacion(de, a, t.toDouble(), DateTime.tryParse('${j['date']}') ?? DateTime.now(),
              'currency-api', false);
        }
      } catch (_) {}
    }
    return null;
  }
}