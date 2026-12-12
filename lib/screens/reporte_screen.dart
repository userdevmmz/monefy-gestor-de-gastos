import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../models/categoria.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/transacciones_provider.dart';
import '../providers/usuario_provider.dart';
import '../widgets/donut_chart.dart';

class ReporteScreen extends StatelessWidget {
  const ReporteScreen({super.key});

  List<MapEntry<String, double>> _topesSugeridos(ResumenMes r, Map<String, double> limites, ScoreMoneyf score) {
    const prescindibles = {'ocio', 'compras'};
    final gastos = r.gastosPorCategoria;
    final ids = <String>{
      ...gastos.keys,
      ...limites.entries.where((e) => e.value > 0).map((e) => e.key),
    };

    final lista = <MapEntry<String, double>>[];
    for (final id in ids) {
      final usado = gastos[id] ?? 0;
      final tope = limites[id] ?? 0;
      double base = (tope > 0 && usado <= tope) ? tope : usado;
      if (score.total < 80 && prescindibles.contains(id) && usado > 0) {
        base = usado * 0.85;
      }
      final sugerido = (base / 50).ceil() * 50.0;
      if (sugerido > 0) lista.add(MapEntry(id, sugerido));
    }
    lista.sort((a, b) => b.value.compareTo(a.value));
    return lista;
  }

  PdfColor _pdfColor(Color c) => PdfColor(c.r, c.g, c.b);

  /// Dibuja la dona (mismos colores y estilo de la pantalla) como imagen para incrustarla en el PDF.
  Future<pw.MemoryImage?> _donutImagen(List<MapEntry<String, double>> cats, double total) async {
    if (cats.isEmpty || total <= 0) return null;
    const lado = 520.0;
    const trazo = 104.0;
    final grabador = ui.PictureRecorder();
    final canvas = Canvas(grabador, const Rect.fromLTWH(0, 0, lado, lado));
    final rect = Rect.fromCircle(center: const Offset(lado / 2, lado / 2), radius: (lado - trazo) / 2);
    double inicio = -math.pi / 2;
    for (final e in cats) {
      final barrido = e.value / total * 2 * math.pi;
      final pincel = Paint()
        ..color = categoriaPorId(e.key).colorGrafica
        ..style = PaintingStyle.stroke
        ..strokeWidth = trazo;
      final dibujar = cats.length == 1 ? barrido : math.max(barrido - 0.04, 0.001);
      canvas.drawArc(rect, inicio, dibujar, false, pincel);
      inicio += barrido;
    }
    final imagen = await grabador.endRecording().toImage(lado.toInt(), lado.toInt());
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    if (datos == null) return null;
    return pw.MemoryImage(datos.buffer.asUint8List());
  }

  /// Abre el diálogo del sistema para imprimir o guardar el reporte como PDF.
  Future<void> _exportarPdf(UsuarioProvider usuario, ResumenMes r, ScoreMoneyf score,
      List<MapEntry<String, double>> topes, DateTime ahora) async {
    final cats = r.gastosPorCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final morado = _pdfColor(AppColors.primary);
    final gris = PdfColors.grey700;
    final donut = await _donutImagen(cats, r.gastos);
    final doc = pw.Document();

    pw.Widget titulo(String texto) => pw.Padding(
          padding: pw.EdgeInsets.only(top: 20, bottom: 8),
          child: pw.Text(texto, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        );

    pw.Widget fila(String izquierda, String derecha, {PdfColor? punto}) => pw.Padding(
          padding: pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(children: [
                if (punto != null)
                  pw.Container(
                    width: 8,
                    height: 8,
                    margin: pw.EdgeInsets.only(right: 8),
                    decoration: pw.BoxDecoration(color: punto, shape: pw.BoxShape.circle),
                  ),
                pw.Text(izquierda, style: pw.TextStyle(fontSize: 11, color: gris)),
              ]),
              pw.Text(derecha, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        );

    pw.Widget total(String etiqueta, String valor, PdfColor color) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(etiqueta, style: pw.TextStyle(fontSize: 11, color: gris)),
            pw.SizedBox(height: 2),
            pw.Text(valor, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(36),
        build: (ctx) => [
          pw.Text('${nombreApp.toUpperCase()} · FINANZAS PERSONALES',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: morado)),
          pw.SizedBox(height: 4),
          pw.Text(usuario.nombre, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.Text('${nombreMes(ahora.month)} de ${ahora.year}', style: pw.TextStyle(fontSize: 11, color: gris)),
          pw.Divider(color: PdfColors.grey300),
          pw.Text('SCORE ${nombreApp.toUpperCase()}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: gris)),
          pw.Text('${score.total} / 100',
              style: pw.TextStyle(fontSize: 30, fontWeight: pw.FontWeight.bold, color: morado)),
          pw.Divider(color: PdfColors.grey300),
          pw.Row(
            children: [
              pw.Expanded(child: total('Ingresos', '\$${dinero(r.ingresos)}', _pdfColor(const Color(0xFF288755)))),
              pw.Expanded(child: total('Gastos', '\$${dinero(r.gastos)}', _pdfColor(const Color(0xFFE74C68)))),
            ],
          ),
          titulo('Distribución de gastos'),
          if (cats.isEmpty)
            pw.Text('Aún no hay gastos registrados este mes.', style: pw.TextStyle(fontSize: 11, color: gris))
          else
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (donut != null) pw.Image(donut, width: 120, height: 120),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      for (final e in cats)
                        fila(
                          categoriaPorId(e.key).nombre,
                          '\$${dinero(e.value)} · ${r.gastos > 0 ? (e.value / r.gastos * 100).round() : 0}%',
                          punto: _pdfColor(categoriaPorId(e.key).colorGrafica),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          titulo('Diagnóstico'),
          pw.Text(score.diagnostico, style: pw.TextStyle(fontSize: 11, color: gris, lineSpacing: 3)),
          if (topes.isNotEmpty) ...[
            titulo('Topes sugeridos para ${nombreMes(ahora.month + 1)}'),
            for (final e in topes) fila(categoriaPorId(e.key).nombre, '\$${dinero(e.value)}'),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Reporte_${nombreApp}_${ahora.year}_${ahora.month.toString().padLeft(2, '0')}',
      onLayout: (_) async => doc.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final usuario = context.watch<UsuarioProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;
    final divisor = esOscuro ? const Color(0xFF3A3A40) : const Color(0xFFF1F0F5);

    final ahora = DateTime.now();
    final r = ResumenMes(trans.transacciones, ahora);
    final score = calcularScore(r, pres.limites);
    final topes = _topesSugeridos(r, pres.limites, score);
    final cats = r.gastosPorCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final textoPrincipal = Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textTitle;

    Widget titulo(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textoPrincipal)),
        );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Reporte $nombreApp', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: superficie,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${nombreApp.toUpperCase()} · FINANZAS PERSONALES',
                                style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: AppColors.primary)),
                            const SizedBox(height: 4),
                            Text(usuario.nombre,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textoPrincipal)),
                            const SizedBox(height: 2),
                            Text('${nombreMes(ahora.month)} de ${ahora.year}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(16)),
                        child: Icon(Icons.account_balance_wallet_outlined, size: 22, color: AppColors.primary),
                      ),
                    ],
                  ),
                  Divider(height: 28, color: divisor),
                  Text('SCORE ${nombreApp.toUpperCase()}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                  const SizedBox(height: 4),
                  Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${score.total}',
                        style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    TextSpan(text: '  / 100', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 15)),
                  ])),
                  Divider(height: 28, color: divisor),
                  Row(
                    children: [
                      Expanded(child: _total(context, 'Ingresos', '\$${dinero(r.ingresos)}', const Color(0xFF288755))),
                      Expanded(child: _total(context, 'Gastos', '\$${dinero(r.gastos)}', const Color(0xFFE74C68))),
                    ],
                  ),
                  const SizedBox(height: 22),
                  titulo('Distribución de gastos'),
                  if (cats.isEmpty)
                    Text('Aún no hay gastos registrados este mes.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12))
                  else
                    Row(
                      children: [
                        DonutChart(
                          size: 130,
                          strokeWidth: 26,
                          redondeado: false,
                          subtituloArriba: true,
                          colorTitulo: textoPrincipal,
                          segments: cats.map((e) => DonutSegment(e.value, categoriaPorId(e.key).colorGrafica)).toList(),
                          centerTitle: '\$${dinero(r.gastos)}',
                          centerSubtitle: 'Gastos',
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: cats.take(4).map((e) {
                              final cat = categoriaPorId(e.key);
                              final p = (e.value / r.gastos * 100).round();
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
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textoPrincipal)),
                                          Text('$p% del total',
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
                  const SizedBox(height: 22),
                  titulo('Diagnóstico'),
                  Text(score.diagnostico,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.5)),
                  const SizedBox(height: 22),
                  titulo('Topes sugeridos para ${nombreMes(ahora.month + 1)}'),
                  if (topes.isEmpty)
                    Text('Registra gastos este mes para recibir sugerencias de topes.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12))
                  else
                    for (var i = 0; i < topes.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: divisor),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(categoriaPorId(topes[i].key).nombre,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
                            Text('\$${dinero(topes[i].value)}',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: textoPrincipal)),
                          ],
                        ),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _exportarPdf(usuario, r, score, topes, ahora),
                icon: const Icon(Icons.description_outlined, size: 18, color: Colors.white),
                label: const Text('Imprimir / guardar como PDF',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _total(BuildContext context, String label, String valor, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
        const SizedBox(height: 2),
        Text(valor, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}