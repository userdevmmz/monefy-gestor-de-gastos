import '../models/categoria.dart';
import '../models/transaccion.dart';
import 'monedas.dart';

const List<String> mesesEs = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
];

String nombreMes(int mes) => mesesEs[(mes - 1) % 12];

String dinero(double v, {int decimales = 0}) {
  final texto = v.abs().toStringAsFixed(decimales);
  final partes = texto.split('.');
  final entero = partes[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return partes.length > 1 ? '$entero.${partes[1]}' : entero;
}
/// Igual que dinero(), pero con el símbolo y el formato de la moneda elegida.
String dineroM(double v, {int decimales = 0}) => Moneda.formatear(v, decimales: decimales);

/// Versión para el PDF del reporte.
String dineroPdf(double v, {int decimales = 0}) => Moneda.formatear(v, decimales: decimales, pdf: true);
class ResumenMes {
  final DateTime mes;
  final List<Transaccion> movimientos;

  ResumenMes(List<Transaccion> todas, this.mes)
      : movimientos = todas
            .where((t) => t.fecha.year == mes.year && t.fecha.month == mes.month)
            .toList();

  double get ingresos => movimientos
      .where((t) => t.tipo == TipoTransaccion.ingreso)
      .fold(0.0, (s, t) => s + t.monto);

  double get gastos => movimientos
      .where((t) => t.tipo == TipoTransaccion.gasto)
      .fold(0.0, (s, t) => s + t.monto);

  double get balance => ingresos - gastos;

  Map<String, double> get gastosPorCategoria {
    final mapa = <String, double>{};
    for (final t in movimientos.where((t) => t.tipo == TipoTransaccion.gasto)) {
      mapa[t.categoriaId] = (mapa[t.categoriaId] ?? 0) + t.monto;
    }
    return mapa;
  }

  int get diasDelMes => DateTime(mes.year, mes.month + 1, 0).day;

  int get diasTranscurridos {
    final ahora = DateTime.now();
    if (ahora.year == mes.year && ahora.month == mes.month) return ahora.day;
    final esPasado = DateTime(mes.year, mes.month).isBefore(DateTime(ahora.year, ahora.month));
    return esPasado ? diasDelMes : 1;
  }

  double get promedioDiario => gastos / diasTranscurridos;
  double get proyeccionCierre => promedioDiario * diasDelMes;
}

double presupuestoGlobal(ResumenMes r, Map<String, double> limites) {
  final suma = limites.values.where((v) => v > 0).fold(0.0, (s, v) => s + v);
  return suma > 0 ? suma : r.ingresos;
}

enum EstadoRitmo { sinDatos, dentro, riesgo }

EstadoRitmo estadoRitmo(ResumenMes r, Map<String, double> limites) {
  final global = presupuestoGlobal(r, limites);
  if (global <= 0 || r.gastos <= 0) return EstadoRitmo.sinDatos;
  return r.proyeccionCierre <= global ? EstadoRitmo.dentro : EstadoRitmo.riesgo;
}

class ScoreMoneyf {
  final int ahorro;
  final int presupuesto;
  final int ritmo;
  final bool sinDatos;
  final bool sinTopes;

  const ScoreMoneyf({
    required this.ahorro,
    required this.presupuesto,
    required this.ritmo,
    required this.sinDatos,
    required this.sinTopes,
  });

  int get total => ahorro + presupuesto + ritmo;

  String get etiqueta {
    if (sinDatos) return 'Sin datos todavía';
    if (total >= 80) return 'Salud financiera excelente';
    if (total >= 50) return 'Salud financiera estable';
    return 'Salud financiera en riesgo';
  }

  String get diagnostico {
    if (sinDatos) return 'Registra tus primeros ingresos y gastos para calcular tu score.';
    if (total >= 80) return 'Excelente gestión de recursos. Mantienes un ritmo de ahorro óptimo.';
    if (total >= 50) return 'Tu salud financiera es estable. Ajustar algunos gastos puede darte más margen para ahorrar.';
    return 'Atención: tus gastos superan el límite recomendado. Se sugiere recortar un 15% en categorías prescindibles.';
  }
}

ScoreMoneyf calcularScore(ResumenMes r, Map<String, double> limites) {
  final topes = Map<String, double>.from(limites)..removeWhere((_, v) => v <= 0);

  int ahorro = 0;
  if (r.ingresos > 0) {
    final tasa = (r.ingresos - r.gastos) / r.ingresos;
    ahorro = ((tasa / 0.20).clamp(0.0, 1.0) * 40).round();
  }

  int presupuesto = 0;
  if (topes.isNotEmpty) {
    final gastos = r.gastosPorCategoria;
    final respetados = topes.entries.where((e) => (gastos[e.key] ?? 0) <= e.value).length;
    presupuesto = ((respetados / topes.length) * 40).round();
  }

  int ritmo = 0;
  final global = presupuestoGlobal(r, limites);
  if (global > 0) {
    final proy = r.proyeccionCierre;
    ritmo = proy <= global ? 20 : ((global / proy) * 20).round();
  }

  return ScoreMoneyf(
    ahorro: ahorro,
    presupuesto: presupuesto,
    ritmo: ritmo,
    sinDatos: r.movimientos.isEmpty,
    sinTopes: topes.isEmpty,
  );
}

enum TipoAlerta { presupuesto, hormiga, recordatorio }

class AlertaApp {
  final TipoAlerta tipo;
  final String titulo;
  final String mensaje;
  final double? progreso;
  final String? detalle;
  final bool pendiente;

  const AlertaApp({
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    this.progreso,
    this.detalle,
    this.pendiente = true,
  });
}

List<AlertaApp> generarAlertas({
  required List<Transaccion> todas,
  required Map<String, double> limites,
}) {
  final ahora = DateTime.now();
  final resumen = ResumenMes(todas, ahora);
  final alertas = <AlertaApp>[];

  final gastos = resumen.gastosPorCategoria;
  limites.forEach((id, limite) {
    if (limite <= 0) return;
    final usado = gastos[id] ?? 0;
    final p = usado / limite;
    if (p >= 0.8) {
      alertas.add(AlertaApp(
        tipo: TipoAlerta.presupuesto,
        titulo: p >= 1 ? 'Presupuesto excedido' : 'Presupuesto cerca del límite',
        mensaje: '${categoriaPorId(id).nombre} ya utiliza ${(p * 100).round()}% de tu tope mensual.',
        progreso: p.clamp(0.0, 1.0),
        detalle: '${dineroM(usado)} de ${dineroM(limite)}',
      ));
    }
  });

  final hace7 = ahora.subtract(const Duration(days: 7));
  final hormiga = todas
      .where((t) =>
          t.tipo == TipoTransaccion.gasto &&
          t.monto <= 60 &&
          t.fecha.isAfter(hace7) &&
          (t.categoriaId == 'comida' || t.categoriaId == 'ocio'))
      .toList();
  if (hormiga.length >= 3) {
    final total = hormiga.fold(0.0, (s, t) => s + t.monto);
    alertas.add(AlertaApp(
      tipo: TipoAlerta.hormiga,
      titulo: 'Gasto hormiga detectado',
      mensaje:
          'Encontramos ${hormiga.length} compras pequeñas esta semana (${dineroM(total)}). Reducir estos consumos te ayudaría a ahorrar más.',
    ));
  }

  final registroHoy = todas.any((t) =>
      t.fecha.year == ahora.year && t.fecha.month == ahora.month && t.fecha.day == ahora.day);
  alertas.add(registroHoy
      ? const AlertaApp(
          tipo: TipoAlerta.recordatorio,
          titulo: 'Todo al día',
          mensaje: 'Ya registraste movimientos hoy. Tu recordatorio diario está completo.',
          pendiente: false,
        )
      : const AlertaApp(
          tipo: TipoAlerta.recordatorio,
          titulo: 'Aún no registras nada hoy',
          mensaje: 'Anota tus movimientos de hoy para mantener tu score al día.',
        ));

  return alertas;
}