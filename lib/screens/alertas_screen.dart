import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/transacciones_provider.dart';

class AlertasScreen extends StatelessWidget {
  const AlertasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final alertas = generarAlertas(todas: trans.transacciones, limites: pres.limites);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Alertas inteligentes', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: alertas.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _TarjetaAlerta(alerta: alertas[i], esOscuro: esOscuro),
        ),
      ),
    );
  }
}

class _TarjetaAlerta extends StatelessWidget {
  final AlertaApp alerta;
  final bool esOscuro;
  const _TarjetaAlerta({required this.alerta, required this.esOscuro});

  @override
  Widget build(BuildContext context) {
    Color fondo;
    Color fondoIcono;
    Color acento;
    Color texto;
    Color textoSec;
    IconData icono;

    if (alerta.tipo == TipoAlerta.presupuesto) {
      fondo = const Color(0xFFFFF3DC);
      fondoIcono = const Color(0xFFFFE3A8);
      acento = const Color(0xFFC77D16);
      texto = const Color(0xFF5A3A00);
      textoSec = const Color(0xFF8A5A00);
      icono = Icons.error_outline;
    } else if (alerta.tipo == TipoAlerta.hormiga) {
      fondo = AppColors.primaryTint;
      fondoIcono = AppColors.primarySoft;
      acento = AppColors.primary;
      texto = const Color(0xFF2E2150);
      textoSec = const Color(0xFF5B478E);
      icono = Icons.local_cafe_outlined;
    } else {
      fondo = esOscuro ? AppColors.surfaceDark : Colors.white;
      fondoIcono = alerta.pendiente ? (esOscuro ? const Color(0xFF34343A) : const Color(0xFFF4F3F8)) : const Color(0xFFE2F6EE);
      acento = alerta.pendiente ? AppColors.primary : const Color(0xFF27784E);
      texto = esOscuro ? AppColors.textTitleDark : AppColors.textTitle;
      textoSec = esOscuro ? AppColors.textSecondaryDark : AppColors.textSecondary;
      icono = alerta.pendiente ? Icons.notifications_none : Icons.check;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: fondoIcono, borderRadius: BorderRadius.circular(12)),
            child: Icon(icono, color: acento, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alerta.titulo, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: texto)),
                const SizedBox(height: 4),
                Text(alerta.mensaje, style: TextStyle(fontSize: 12, color: textoSec, height: 1.35)),
                if (alerta.progreso != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: alerta.progreso,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.7),
                      valueColor: AlwaysStoppedAnimation((alerta.progreso ?? 0) >= 1 ? AppColors.gastoColor : acento),
                    ),
                  ),
                  if (alerta.detalle != null) ...[
                    const SizedBox(height: 4),
                    Text(alerta.detalle!, style: TextStyle(fontSize: 11, color: textoSec)),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}