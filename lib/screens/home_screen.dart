import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/page_transitions.dart';
import '../models/categoria.dart';
import '../models/transaccion.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/transacciones_provider.dart';
import '../providers/usuario_provider.dart';
import '../widgets/donut_chart.dart';
import 'alertas_screen.dart';
import 'registrar_screen.dart';
import 'score_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final usuario = context.watch<UsuarioProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;

    final ahora = DateTime.now();
    final resumen = ResumenMes(trans.transacciones, ahora);
    final anterior = ResumenMes(trans.transacciones, DateTime(ahora.year, ahora.month - 1));
    final score = calcularScore(resumen, pres.limites);
    final alertas = generarAlertas(todas: trans.transacciones, limites: pres.limites);
    final hayPendientes = alertas.any((a) => a.pendiente);
    final recientes = trans.transaccionesOrdenadas.take(4).toList();
    final gastoHoy = trans.transacciones
        .where((t) =>
            t.tipo == TipoTransaccion.gasto &&
            t.fecha.year == ahora.year &&
            t.fecha.month == ahora.month &&
            t.fecha.day == ahora.day)
        .fold<double>(0, (suma, t) => suma + t.monto);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _saludo(context, usuario, superficie, hayPendientes),
              const SizedBox(height: 18),
              _hero(resumen, anterior),
              const SizedBox(height: 16),
              _accesosRapidos(context, superficie),
              const SizedBox(height: 24),
              _ritmo(context, superficie, resumen, pres.limites, gastoHoy),
              const SizedBox(height: 16),
              _saludFinanciera(context, esOscuro, score),
              const SizedBox(height: 24),
              _distribucion(context, superficie, resumen),
              const SizedBox(height: 24),
              _recientes(context, superficie, recientes),
            ],
          ),
        ),
      ),
    );
  }

  Widget _saludo(BuildContext context, UsuarioProvider usuario, Color superficie, bool hayPendientes) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text('Hola, ${usuario.nombre} 👋',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        GestureDetector(
          onTap: () => Navigator.push(context, rutaConTransicion(const AlertasScreen())),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: superficie, shape: BoxShape.circle),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.notifications_outlined, color: AppColors.primary, size: 22),
                if (hayPendientes)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53935),
                        shape: BoxShape.circle,
                        border: Border.all(color: superficie, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero(ResumenMes resumen, ResumenMes anterior) {
    String textoTendencia;
    IconData iconoTendencia;
    if (anterior.gastos > 0) {
      final cambio = (resumen.gastos - anterior.gastos) / anterior.gastos * 100;
      final menos = cambio <= 0;
      textoTendencia =
          '${cambio.abs().toStringAsFixed(1)}% ${menos ? 'menos' : 'más'} gasto vs. ${nombreMes(anterior.mes.month)}';
      iconoTendencia = menos ? Icons.trending_down : Icons.trending_up;
    } else {
      textoTendencia = 'Sin datos del mes anterior';
      iconoTendencia = Icons.remove;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryContainer, AppColors.primaryLight],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Balance del mes', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: resumen.balance),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text('${v < 0 ? '-' : ''}\$${dinero(v)}',
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(iconoTendencia, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(textoTendencia,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _datoHero('Ingresos', '\$${dinero(resumen.ingresos)}')),
                Expanded(child: _datoHero('Gastos', '\$${dinero(resumen.gastos)}')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _datoHero(String label, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 2),
        Text(valor, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _accesosRapidos(BuildContext context, Color superficie) {
    Widget boton(String texto, IconData icono, Color fondoIcono, Color colorIcono, TipoTransaccion tipo) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(context, rutaConTransicion(RegistrarScreen(tipoInicial: tipo))),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(18)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: fondoIcono, shape: BoxShape.circle),
                  child: Icon(icono, size: 16, color: colorIcono),
                ),
                const SizedBox(width: 8),
                Text(texto,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        boton('Nuevo gasto', Icons.south_west, AppColors.gastoSoft, AppColors.gastoColor, TipoTransaccion.gasto),
        const SizedBox(width: 10),
        boton('Nuevo ingreso', Icons.north_east, const Color(0xFFD1FAE5), const Color(0xFF047857),
            TipoTransaccion.ingreso),
      ],
    );
  }

    Widget _ritmo(BuildContext context, Color superficie, ResumenMes r, Map<String, double> limites, double gastoHoy) {
    final estado = estadoRitmo(r, limites);
    final progreso = r.diasTranscurridos / r.diasDelMes;

    Widget badge;
    Color colorProyeccion = Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textTitle;
    if (estado == EstadoRitmo.riesgo) {
      colorProyeccion = const Color(0xFFB45309);
      badge = _badge('Zona de riesgo', const Color(0xFFFEF3C7), const Color(0xFF78350F));
    } else if (estado == EstadoRitmo.dentro) {
      colorProyeccion = const Color(0xFF047857);
      badge = _badge('Dentro del límite', const Color(0xFFD1FAE5), const Color(0xFF065F46));
    } else {
      badge = const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.speed, size: 20, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Tu ritmo este mes',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            badge,
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gastado hoy', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                      const SizedBox(height: 2),
                      Text('\$${dinero(gastoHoy)}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Cierre estimado', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                      const SizedBox(height: 2),
                      Text('\$${dinero(r.proyeccionCierre)}',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colorProyeccion)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text('${r.diasTranscurridos} de ${r.diasDelMes} días',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                  Text('${(progreso * 100).round()}% del mes',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    children: [
                      Container(color: context.suave),
                      FractionallySizedBox(
                        widthFactor: progreso.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [AppColors.primary, Color(0xFFF59E0B)]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _badge(String texto, Color fondo, Color colorTexto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colorTexto)),
    );
  }

  Widget _saludFinanciera(BuildContext context, bool esOscuro, ScoreMoneyf score) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(context, rutaConTransicion(const ScoreScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: esOscuro ? AppColors.surfaceDark : AppColors.primaryTint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(16)),
              child: Icon(Icons.verified_user_outlined, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SALUD FINANCIERA',
                      style: TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.8)),
                  const SizedBox(height: 2),
                  Text('Score $nombreApp: ${score.total} / 100',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text('Toca para conocer tu diagnóstico',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.secundario),
          ],
        ),
      ),
    );
  }

  Widget _distribucion(BuildContext context, Color superficie, ResumenMes r) {
    final entradas = r.gastosPorCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = r.gastos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('En qué se va tu dinero',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
            Text('Ver análisis',
                style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(20)),
          child: entradas.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text('Registra un gasto para ver tu distribución',
                        style: TextStyle(color: context.secundario, fontSize: 12)),
                  ),
                )
              : Row(
                  children: [
                    DonutChart(
                      size: 130,
                      strokeWidth: 14,
                      segments: entradas.map((e) => DonutSegment(e.value, categoriaPorId(e.key).colorGrafica)).toList(),
                      centerTitle: '\$${dinero(total)}',
                      centerSubtitle: 'Gastos',
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: entradas.take(4).map((e) {
                          final cat = categoriaPorId(e.key);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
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
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
                                      Text('${(e.value / total * 100).round()}%',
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
        ),
      ],
    );
  }

  Widget _recientes(BuildContext context, Color superficie, List<Transaccion> recientes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Movimientos recientes',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
            Text('Ver todos',
                style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(20)),
          child: recientes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                      child: Text('Aún no tienes movimientos', style: TextStyle(color: context.secundario))),
                )
              : Column(children: recientes.map((t) => _movimientoTile(context, t)).toList()),
        ),
      ],
    );
  }

  Widget _movimientoTile(BuildContext context, Transaccion t) {
    final cat = categoriaPorId(t.categoriaId);
    final esGasto = t.tipo == TipoTransaccion.gasto;
    final color = esGasto ? const Color(0xFFF43F5E) : const Color(0xFF059669);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: cat.colorFondo, shape: BoxShape.circle),
            child: Icon(cat.icono, size: 20, color: cat.colorIcono),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.nota != null && t.nota!.isNotEmpty ? t.nota! : cat.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
                Text('${cat.nombre} · ${_formatearFecha(t.fecha)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ],
            ),
          ),
          Text('${esGasto ? '-' : '+'}\$${dinero(t.monto)}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: color)),
        ],
      ),
    );
  }

  String _formatearFecha(DateTime fecha) {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    final hora = '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
    if (dia == hoy) return 'Hoy, $hora';
    if (dia == hoy.subtract(const Duration(days: 1))) return 'Ayer, $hora';
    return '${fecha.day} ${nombreMes(fecha.month).substring(0, 3)}';
  }
}