import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/transacciones_provider.dart';

class ScoreScreen extends StatelessWidget {
  const ScoreScreen({super.key});

  Color _colorScore(int total) {
    if (total <= 40) return AppColors.gastoColor;
    if (total <= 70) return const Color(0xFFC77D16);
    return const Color(0xFF27784E);
  }

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;

    final ahora = DateTime.now();
    final resumen = ResumenMes(trans.transacciones, ahora);
    final score = calcularScore(resumen, pres.limites);
    final color = _colorScore(score.total);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Score Monefy', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(24)),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: score.total / 100),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => SizedBox(
                      width: 190,
                      height: 190,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(190, 190),
                            painter: _GaugePainter(
                              progreso: v,
                              color: color,
                              pista: esOscuro ? const Color(0xFF3A3A40) : const Color(0xFFECEAF7),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${(v * 100).round()}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(fontSize: 48, fontWeight: FontWeight.w800, height: 1)),
                              const SizedBox(height: 4),
                              Text('de 100 puntos', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(score.etiqueta.toUpperCase(),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  Text('Calculado con tus movimientos de ${nombreMes(ahora.month)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text('Qué compone tu score',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  _metrica(context, 'Capacidad de ahorro', score.ahorro, 40, const Color(0xFF27784E)),
                  const SizedBox(height: 18),
                  _metrica(context, 'Control presupuestal', score.presupuesto, 40, AppColors.primary),
                  const SizedBox(height: 18),
                  _metrica(context, 'Estabilidad de ritmo', score.ritmo, 20, const Color(0xFFC77D16)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: esOscuro ? AppColors.surfaceDark : AppColors.primaryTint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: esOscuro ? const Color(0xFF3A3A40) : const Color(0xFFE4E1F5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('Tu diagnóstico',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(score.diagnostico,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.45)),
                  if (score.sinTopes && !score.sinDatos) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Tip: define topes por categoría en Perfil para activar "Control presupuestal".',
                      style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metrica(BuildContext context, String titulo, int puntos, int maximo, Color color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
            Text('$puntos / $maximo pts', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: puntos / maximo,
            minHeight: 8,
            backgroundColor: context.suave,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progreso;
  final Color color;
  final Color pista;
  _GaugePainter({required this.progreso, required this.color, required this.pista});

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 10.0;
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, size.width - grosor, size.height - grosor);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..color = pista;
    canvas.drawArc(rect, 0, 6.28319, false, paint);
    paint.color = color;
    canvas.drawArc(rect, -1.5708, 6.28319 * progreso, false, paint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) => true;
}