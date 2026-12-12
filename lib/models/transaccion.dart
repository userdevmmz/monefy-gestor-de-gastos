enum TipoTransaccion { ingreso, gasto }

class Transaccion {
  final String id;
  final double monto; // siempre en tu moneda principal (la que usa toda la app)
  final TipoTransaccion tipo;
  final String categoriaId;
  final DateTime fecha;
  final String? nota;

  // Solo si el movimiento se registró en otra moneda (si no, quedan en null):
  final double? montoOriginal;
  final String? monedaOriginal;
  final String? monedaConvertida;
  final double? tasaCambio;

  Transaccion({
    required this.id,
    required this.monto,
    required this.tipo,
    required this.categoriaId,
    required this.fecha,
    this.nota,
    this.montoOriginal,
    this.monedaOriginal,
    this.monedaConvertida,
    this.tasaCambio,
  });

  bool get esConvertido => montoOriginal != null && monedaOriginal != null;
}