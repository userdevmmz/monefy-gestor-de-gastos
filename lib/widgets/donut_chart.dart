import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class DonutSegment {
  final double value;
  final Color color;
  DonutSegment(this.value, this.color);
}

class DonutChart extends StatelessWidget {
  final List<DonutSegment> segments;
  final double size;
  final double strokeWidth;
  final String centerTitle;
  final String centerSubtitle;

  /// true: extremos redondeados (estilo por defecto). false: extremos planos con una separación fina.
  final bool redondeado;

  /// Color del número central. Si es null usa el color del acento.
  final Color? colorTitulo;

  /// true: el texto pequeño ("Gastos") va arriba del monto.
  final bool subtituloArriba;

  const DonutChart({
    super.key,
    required this.segments,
    this.size = 160,
    this.strokeWidth = 16,
    required this.centerTitle,
    required this.centerSubtitle,
    this.redondeado = true,
    this.colorTitulo,
    this.subtituloArriba = false,
  });

  @override
  Widget build(BuildContext context) {
    final titulo = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(centerTitle,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: colorTitulo ?? AppColors.primary)),
    );
    final subtitulo = Text(centerSubtitle,
        style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color));

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutPainter(segments: segments, strokeWidth: strokeWidth, redondeado: redondeado),
          ),
          Padding(
            padding: EdgeInsets.all(strokeWidth + 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: subtituloArriba ? [subtitulo, titulo] : [titulo, subtitulo],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  final double strokeWidth;
  final bool redondeado;
  _DonutPainter({required this.segments, required this.strokeWidth, required this.redondeado});

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    if (total <= 0) return;
    final center = (Offset.zero & size).center;
    final radius = (size.width - strokeWidth) / 2;
    double startAngle = -1.5708;

    for (final seg in segments) {
      final sweep = (seg.value / total) * 6.28319;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = redondeado ? StrokeCap.round : StrokeCap.butt;
      final dibujar = redondeado ? sweep * 0.97 : (segments.length == 1 ? sweep : (sweep - 0.04).clamp(0.001, 6.3));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dibujar,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}