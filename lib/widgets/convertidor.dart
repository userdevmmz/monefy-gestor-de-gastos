import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/monedas.dart';
import '../providers/conversion_provider.dart';

const _codigos = ['USD', 'EUR', 'MXN', 'GBP', 'COP', 'ARS', 'CLP', 'PEN', 'BRL', 'UYU'];

/// Abre la hoja de conversión. Devuelve el resultado si el usuario toca "Usar este monto".
Future<ResultadoConversion?> mostrarConvertidor(BuildContext context) {
  return showModalBottomSheet<ResultadoConversion>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.superficie,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const _Convertidor(),
  );
}

class _Convertidor extends StatefulWidget {
  const _Convertidor();

  @override
  State<_Convertidor> createState() => _ConvertidorState();
}

class _ConvertidorState extends State<_Convertidor> {
  final _monto = TextEditingController();
  String _de = 'EUR';
  ResultadoConversion? _resultado;

  @override
  void initState() {
    super.initState();
    if (_de == Moneda.actual.codigo) _de = 'USD';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ConversionProvider>().limpiar();
    });
  }

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  Future<void> _calcular() async {
    final m = double.tryParse(_monto.text.trim().replaceAll(',', '.'));
    if (m == null || m <= 0) {
      setState(() => _resultado = null);
      return;
    }
    final r = await context.read<ConversionProvider>().convertir(m, _de, Moneda.actual.codigo);
    if (!mounted) return;
    setState(() => _resultado = r);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ConversionProvider>();
    final destino = Moneda.actual.codigo;
    final r = _resultado;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Convertir a $destino',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Escribe el monto en otra moneda y lo pasamos a la tuya.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _monto,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(hintText: '500'),
                    onSubmitted: (_) => _calcular(),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _de,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final c in _codigos)
                      if (c != destino) DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setState(() {
                    _de = v ?? _de;
                    _resultado = null;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: prov.cargando ? null : _calcular,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: prov.cargando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Calcular', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            if (prov.aviso != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(14)),
                child: Text(prov.aviso!,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF78350F), fontWeight: FontWeight.w600)),
              ),
            ],
            if (r != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r.montoOriginal.toStringAsFixed(2)} ${r.monedaOriginal} ≈',
                        style: TextStyle(fontSize: 12, color: context.secundario)),
                    Text('${Moneda.actual.simbolo}${r.montoConvertido.toStringAsFixed(2)} ${r.monedaConvertida}',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Text('Tasa: 1 ${r.monedaOriginal} = ${r.tasa.toStringAsFixed(4)} ${r.monedaConvertida} · ${r.fuente}',
                        style: TextStyle(fontSize: 11, color: context.secundario)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, r),
                  style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                  child: const Text('Usar este monto', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}