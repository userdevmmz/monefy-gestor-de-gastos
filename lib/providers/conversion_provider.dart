import 'package:flutter/foundation.dart';
import '../services/conversion_service.dart';

class ResultadoConversion {
  final double montoOriginal;
  final String monedaOriginal;
  final double montoConvertido;
  final String monedaConvertida;
  final double tasa;
  final String fuente;
  final bool esRespaldo;
  final DateTime fecha;
  const ResultadoConversion({
    required this.montoOriginal,
    required this.monedaOriginal,
    required this.montoConvertido,
    required this.monedaConvertida,
    required this.tasa,
    required this.fuente,
    required this.esRespaldo,
    required this.fecha,
  });
}

class ConversionProvider extends ChangeNotifier {
  bool _cargando = false;
  String? _aviso;
  ResultadoConversion? _ultimo;

  bool get cargando => _cargando;
  String? get aviso => _aviso;
  ResultadoConversion? get ultimo => _ultimo;

  Future<ResultadoConversion?> convertir(double monto, String de, String a) async {
    _cargando = true;
    _aviso = null;
    notifyListeners();
    try {
      final c = await ConversionService.obtenerTasa(de, a);
      final r = ResultadoConversion(
        montoOriginal: monto,
        monedaOriginal: de.toUpperCase(),
        montoConvertido: (monto * c.tasa * 100).round() / 100,
        monedaConvertida: a.toUpperCase(),
        tasa: c.tasa,
        fuente: c.fuente,
        esRespaldo: c.esRespaldo,
        fecha: c.fecha,
      );
      _ultimo = r;
      if (c.esRespaldo) {
        _aviso = 'Sin conexión: usamos una tasa aproximada. Revisa el monto antes de guardar.';
      }
      return r;
    } on ConversionException catch (e) {
      _ultimo = null;
      _aviso = e.mensaje;
      return null;
    } catch (_) {
      _ultimo = null;
      _aviso = 'No se pudo convertir. Inténtalo de nuevo.';
      return null;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void limpiar() {
    _ultimo = null;
    _aviso = null;
    notifyListeners();
  }
}