import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/monedas.dart';
import '../models/categoria.dart';
import '../models/transaccion.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/transacciones_provider.dart';
import '../widgets/donut_chart.dart';
import '../core/navegacion.dart';

class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  DateTime mes = DateTime(DateTime.now().year, DateTime.now().month);
  bool verAnio = false;

  DateTime get _mesActual => DateTime(DateTime.now().year, DateTime.now().month);
  DateTime get _mesPrevio => DateTime(_mesActual.year, _mesActual.month - 1);

  bool get _esActual =>
      verAnio ? mes.year == _mesActual.year : (mes.year == _mesActual.year && mes.month == _mesActual.month);

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  String _nombrePeriodo(DateTime m) => verAnio ? '${m.year}' : _cap(nombreMes(m.month));
  String get _tituloSelector => verAnio ? 'Año ${mes.year}' : '${_cap(nombreMes(mes.month))} ${mes.year}';

  List<Transaccion> _gastosDe(List<Transaccion> todas, DateTime periodo) {
    return todas
        .where((t) =>
            t.tipo == TipoTransaccion.gasto &&
            t.fecha.year == periodo.year &&
            (verAnio || t.fecha.month == periodo.month))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;

    final todas = trans.transacciones;
    final periodoPrevio = verAnio ? DateTime(mes.year - 1, 1) : DateTime(mes.year, mes.month - 1);

    final gastosActual = _gastosDe(todas, mes);
    final gastosPrevio = _gastosDe(todas, periodoPrevio);
    final total = gastosActual.fold(0.0, (s, t) => s + t.monto);
    final totalPrevio = gastosPrevio.fold(0.0, (s, t) => s + t.monto);

    final porCategoria = <String, double>{};
    for (final t in gastosActual) {
      porCategoria[t.categoriaId] = (porCategoria[t.categoriaId] ?? 0) + t.monto;
    }
    final entradas = porCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const BotonAtras(),
        title: const Text('Estadísticas y análisis', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(child: _selectorMes(context, superficie)),
            const SizedBox(height: 12),
            Center(child: _filtrosPeriodo(superficie)),
            const SizedBox(height: 18),
            _tarjetaTotal(context, superficie, total, totalPrevio),
            const SizedBox(height: 16),
            _tarjetaDistribucion(context, superficie, total, entradas),
            const SizedBox(height: 16),
            _tarjetaComparativa(context, superficie, total, totalPrevio, periodoPrevio),
            if (!verAnio) ...[
              const SizedBox(height: 24),
              _ritmo(context, superficie, ResumenMes(todas, mes), pres.limites),
            ],
          ],
        ),
      ),
    );
  }

  Widget _selectorMes(BuildContext context, Color superficie) {
    Widget flecha(IconData icono, VoidCallback? onTap) {
      return GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icono,
              size: 20,
              color: onTap == null ? context.secundario.withValues(alpha: 0.35) : context.secundario),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          flecha(Icons.chevron_left, () {
            setState(() {
              mes = verAnio ? DateTime(mes.year - 1, mes.month) : DateTime(mes.year, mes.month - 1);
            });
          }),
          const SizedBox(width: 8),
          Text(_tituloSelector,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          flecha(
              Icons.chevron_right,
              _esActual
                  ? null
                  : () {
                      setState(() {
                        mes = verAnio ? DateTime(mes.year + 1, mes.month) : DateTime(mes.year, mes.month + 1);
                      });
                    }),
        ],
      ),
    );
  }

  Widget _filtrosPeriodo(Color superficie) {
    final esEsteMes = !verAnio && mes.year == _mesActual.year && mes.month == _mesActual.month;
    final esMesPrevio = !verAnio && mes.year == _mesPrevio.year && mes.month == _mesPrevio.month;

    Widget pill(String texto, bool activo, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: activo ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
            boxShadow: activo
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))]
                : [],
          ),
          child: Text(texto,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: activo ? Colors.white : context.secundario)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          pill('Este mes', esEsteMes, () => setState(() {
                verAnio = false;
                mes = _mesActual;
              })),
          pill('Mes anterior', esMesPrevio, () => setState(() {
                verAnio = false;
                mes = _mesPrevio;
              })),
          pill('Año ${mes.year}', verAnio, () => setState(() => verAnio = true)),
        ],
      ),
    );
  }

  Widget _pildora({required IconData icono, required String texto, required Color fondo, required Color color}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaTotal(BuildContext context, Color superficie, double total, double totalPrevio) {
    Widget tendencia;
    if (totalPrevio > 0) {
      final cambio = (total - totalPrevio) / totalPrevio * 100;
      final menos = cambio <= 0;
      tendencia = _pildora(
        icono: menos ? Icons.south_east : Icons.north_east,
        texto: menos
            ? '${cambio.abs().toStringAsFixed(1)}% menos · gran ahorro'
            : '${cambio.toStringAsFixed(1)}% más que el período anterior',
        fondo: menos ? const Color(0xFFECFDF5) : const Color(0xFFFFF1F2),
        color: menos ? const Color(0xFF065F46) : const Color(0xFF9F1239),
      );
    } else {
      tendencia = _pildora(
        icono: Icons.remove,
        texto: 'Sin datos del período anterior',
        fondo: context.suave,
        color: context.secundario,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.10), blurRadius: 22, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Gasto total del período',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w500)),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: Icon(Icons.insights, size: 18, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '\$${dinero(total)} ',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              TextSpan(
                  text: Moneda.actual.codigo,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
            ]),
          ),
          const SizedBox(height: 10),
          tendencia,
        ],
      ),
    );
  }

  Widget _tarjetaDistribucion(
      BuildContext context, Color superficie, double total, List<MapEntry<String, double>> entradas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Distribución por categoría',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: superficie,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))],
          ),
          child: entradas.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text('Aún no hay gastos en este período',
                        style: TextStyle(color: context.secundario, fontSize: 13)),
                  ),
                )
              : Column(
                  children: [
                    Row(
                      children: [
                        DonutChart(
                          size: 120,
                          strokeWidth: 13,
                          segments:
                              entradas.map((e) => DonutSegment(e.value, categoriaPorId(e.key).colorGrafica)).toList(),
                          centerTitle: '\$${dinero(total)}',
                          centerSubtitle: 'Gastos',
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            children: entradas.take(4).map((e) {
                              final cat = categoriaPorId(e.key);
                              final pct = total > 0 ? (e.value / total * 100).round() : 0;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(color: cat.colorGrafica, shape: BoxShape.circle)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(cat.nombre,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
                                          Text('$pct% del total',
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ...entradas.map((e) => _filaCategoria(context, e.key, e.value, total)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _filaCategoria(BuildContext context, String categoriaId, double monto, double total) {
    final cat = categoriaPorId(categoriaId);
    final proporcion = total > 0 ? monto / total : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(cat.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: '\$${dinero(monto)} · ',
                    style: TextStyle(fontSize: 12, color: context.secundario)),
                TextSpan(
                    text: '${(proporcion * 100).round()}%',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.titulo)),
              ])),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: proporcion.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: context.suave,
              valueColor: AlwaysStoppedAnimation(cat.colorGrafica),
            ),
          ),
        ],
      ),
    );
  }

  double _alto(double valor, double maximo) => maximo <= 0 ? 4 : (valor / maximo * 100).clamp(4.0, 100.0);

  Widget _tarjetaComparativa(
      BuildContext context, Color superficie, double total, double totalPrevio, DateTime periodoPrevio) {
    final maximo = total > totalPrevio ? total : totalPrevio;
    final diferencia = total - totalPrevio;

    Widget mensaje;
    if (totalPrevio <= 0) {
      mensaje = _barraMensaje(
          Icons.remove, 'Aún no hay datos del período anterior', context.suave, context.secundario);
    } else if (diferencia <= 0) {
      mensaje = _barraMensaje(Icons.trending_down, 'Diferencia favorable: ahorraste \$${dinero(diferencia)}',
          const Color(0xFFECFDF5), const Color(0xFF065F46));
    } else {
      mensaje = _barraMensaje(Icons.trending_up, 'Gastaste \$${dinero(diferencia)} más que el período anterior',
          const Color(0xFFFFF1F2), const Color(0xFF9F1239));
    }

    Widget barra(String nombre, double valor, bool actual) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('\$${dinero(valor)}',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: actual ? FontWeight.w700 : FontWeight.w500,
                  color: actual ? AppColors.primary : context.secundario)),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            width: 56,
            height: _alto(valor, maximo),
            decoration: BoxDecoration(
              color: actual ? AppColors.primary : (context.oscuro ? const Color(0xFF4A4660) : const Color(0xFFE9E5F5)),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              boxShadow: actual
                  ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))]
                  : [],
            ),
          ),
          const SizedBox(height: 6),
          Text(nombre,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: actual ? FontWeight.w700 : FontWeight.w500,
                  color: actual ? Theme.of(context).textTheme.bodyMedium?.color : context.secundario)),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Comparativa ${verAnio ? 'anual' : 'mensual'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('Evolución frente al ciclo previo',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(20)),
                child: Text(verAnio ? 'Anual' : 'Bimestral',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                SizedBox(
                  height: 150,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      barra(_nombrePeriodo(periodoPrevio), totalPrevio, false),
                      const SizedBox(width: 32),
                      barra(_nombrePeriodo(mes), total, true),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                mensaje,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraMensaje(IconData icono, String texto, Color fondo, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(texto,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _ritmo(BuildContext context, Color superficie, ResumenMes r, Map<String, double> limites) {
    final estado = estadoRitmo(r, limites);
    final progreso = (r.diasTranscurridos / r.diasDelMes).clamp(0.0, 1.0);
    final hoy = DateTime.now();
    final gastoHoy = r.movimientos
        .where((t) =>
            t.tipo == TipoTransaccion.gasto &&
            t.fecha.year == hoy.year &&
            t.fecha.month == hoy.month &&
            t.fecha.day == hoy.day)
        .fold<double>(0, (suma, t) => suma + t.monto);

    Widget badge = const SizedBox.shrink();
    Color colorProyeccion = Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textTitle;
    if (estado == EstadoRitmo.riesgo) {
      colorProyeccion = const Color(0xFFB45309);
      badge = _badge(Icons.info_outline, 'Zona de riesgo', const Color(0xFFFFFBEB), const Color(0xFFB45309));
    } else if (estado == EstadoRitmo.dentro) {
      colorProyeccion = const Color(0xFF047857);
      badge = _badge(Icons.check_circle_outline, 'Dentro del límite', const Color(0xFFECFDF5), const Color(0xFF047857));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Tu ritmo este mes',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: superficie,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.suave),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text('Resumen de ritmo financiero',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 16),
              if (gastoHoy > 0) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Gastado hoy', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
                    Text(dineroM(gastoHoy),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Gasto promedio diario', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
                  Text('\$${dinero(r.promedioDiario)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Días transcurridos', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                  Text('${r.diasTranscurridos} de ${r.diasDelMes} días',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progreso,
                  minHeight: 8,
                  backgroundColor: context.suave,
                  valueColor: AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: context.suave),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Proyección de cierre', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                      const SizedBox(height: 2),
                      Text('\$${dinero(r.proyeccionCierre)}',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colorProyeccion)),
                    ],
                  ),
                  badge,
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _badge(IconData icono, String texto, Color fondo, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}