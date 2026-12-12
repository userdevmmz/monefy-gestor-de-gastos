import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/monedas.dart';
import '../models/meta.dart';
import '../providers/metas_provider.dart';

const Color _verde = Color(0xFF2E7D5A);

/// Solo deja escribir montos válidos: hasta 9 dígitos y 2 decimales.
class _FormatoDinero extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue anterior, TextEditingValue nuevo) {
    return RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(nuevo.text) ? nuevo : anterior;
  }
}

String _numeroComoTexto(double v) {
  var t = v.toStringAsFixed(2);
  t = t.replaceAll(RegExp(r'0+$'), '');
  if (t.endsWith('.')) t = t.substring(0, t.length - 1);
  return t;
}

String _fechaLarga(DateTime f) => '${f.day} ${nombreMes(f.month).substring(0, 3)} ${f.year}';

int _diasHasta(DateTime f) {
  final hoy = DateTime.now();
  return DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
}

class MetasScreen extends StatelessWidget {
  const MetasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final metas = context.watch<MetasProvider>().metas;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Metas de ahorro', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nueva meta', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: metas.isEmpty
            ? _vacio(context)
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                children: [
                  _resumen(metas),
                  for (final m in metas) _tarjeta(context, m),
                ],
              ),
      ),
    );
  }

  Widget _vacio(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
              child: Icon(Icons.savings_outlined, size: 42, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text('Aún no tienes metas',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Crea una meta para un viaje, un celular o tu fondo de emergencia, y ve cuánto llevas ahorrado.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resumen(List<Meta> metas) {
    final ahorrado = metas.fold<double>(0, (s, m) => s + m.ahorrado);
    final objetivo = metas.fold<double>(0, (s, m) => s + m.objetivo);
    final cumplidas = metas.where((m) => m.cumplida).length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryLight],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total ahorrado en tus metas', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Text('${dineroM(ahorrado)}',
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('de ${dineroM(objetivo)} · $cumplidas de ${metas.length} cumplidas',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  String? _textoFecha(Meta m) {
    final f = m.fechaLimite;
    if (f == null) return null;
    if (m.cumplida) return 'Meta para el ${_fechaLarga(f)}';
    final dias = _diasHasta(f);
    if (dias < 0) return 'Venció el ${_fechaLarga(f)}';
    if (dias == 0) return 'Vence hoy';
    if (dias == 1) return 'Falta 1 día · ${_fechaLarga(f)}';
    return 'Faltan $dias días · ${_fechaLarga(f)}';
  }

  double? _sugeridoMensual(Meta m) {
    final f = m.fechaLimite;
    if (f == null || m.cumplida) return null;
    final dias = _diasHasta(f);
    if (dias <= 0) return null;
    final meses = (dias / 30).ceil();
    return m.faltante / (meses < 1 ? 1 : meses);
  }

  Widget _tarjeta(BuildContext context, Meta m) {
    final textoFecha = _textoFecha(m);
    final sugerido = _sugeridoMensual(m);
    final color = m.cumplida ? _verde : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: m.cumplida ? _verde.withValues(alpha: 0.15) : AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(iconoDeMeta(m.icono), size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.nombre,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                    if (textoFecha != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(textoFecha, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.secundario),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (v) {
                  if (v == 'ahorro') _agregarAhorro(context, m);
                  if (v == 'editar') _abrirFormulario(context, meta: m);
                  if (v == 'borrar') _confirmarEliminar(context, m);
                },
                itemBuilder: (_) => [
                  _item('ahorro', Icons.add_circle_outline, 'Agregar ahorro'),
                  _item('editar', Icons.edit_outlined, 'Editar meta'),
                  const PopupMenuDivider(),
                  _item('borrar', Icons.delete_outline, 'Eliminar meta', color: AppColors.gastoColor),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: m.progreso,
              minHeight: 10,
              backgroundColor: context.suave,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text('${dineroM(m.ahorrado)} de ${dineroM(m.objetivo)}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.titulo)),
              ),
              Text('${(m.progreso * 100).round()}%',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          if (m.cumplida)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: _verde.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
              child: const Row(
                children: [
                  Icon(Icons.emoji_events_outlined, size: 18, color: _verde),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('¡Meta cumplida! Felicidades 🎉',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _verde)),
                  ),
                ],
              ),
            )
          else ...[
            if (sugerido != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Para llegar a tiempo, ahorra unos ${dineroM(sugerido)} al mes.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _agregarAhorro(context, m),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Agregar ahorro', style: TextStyle(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  PopupMenuItem<String> _item(String valor, IconData icono, String texto, {Color? color}) {
    return PopupMenuItem<String>(
      value: valor,
      child: Row(
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 12),
          Flexible(child: Text(texto, style: TextStyle(fontSize: 14, color: color))),
        ],
      ),
    );
  }

  Future<void> _agregarAhorro(BuildContext context, Meta m) async {
    final proveedor = context.read<MetasProvider>();
    final mensajero = ScaffoldMessenger.of(context);
    final ctrl = TextEditingController();

    final texto = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Agregar ahorro'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.cumplida
                  ? 'Esta meta ya está cumplida.'
                  : 'Te faltan ${dineroM(m.faltante)} para "${m.nombre}".',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_FormatoDinero()],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              decoration: InputDecoration(prefixText: '${Moneda.actual.simbolo} ', hintText: '0.00'),
              onSubmitted: (v) => Navigator.pop(ctx, v),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    if (texto == null) return;
    final monto = double.tryParse(texto.trim());
    if (monto == null || monto <= 0) {
      mensajero.showSnackBar(const SnackBar(content: Text('Escribe un monto mayor que 0')));
      return;
    }
    final error = await proveedor.agregarAhorro(m.id, monto);
    if (error != null) {
      mensajero.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final cumple = !m.cumplida && m.ahorrado + monto >= m.objetivo;
    mensajero.showSnackBar(SnackBar(
      content: Text(cumple ? '¡Felicidades! Cumpliste tu meta "${m.nombre}" 🎉' : 'Ahorro agregado'),
    ));
  }

  void _confirmarEliminar(BuildContext context, Meta m) {
    final proveedor = context.read<MetasProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar esta meta?'),
        content: Text('Se borrará "${m.nombre}" y lo que llevas registrado en ella. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gastoColor, foregroundColor: Colors.white),
            onPressed: () {
              proveedor.eliminar(m.id);
              Navigator.pop(ctx);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

void _abrirFormulario(BuildContext context, {Meta? meta}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.superficie,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => _FormularioMeta(meta: meta),
  );
}

class _FormularioMeta extends StatefulWidget {
  final Meta? meta;
  const _FormularioMeta({this.meta});

  @override
  State<_FormularioMeta> createState() => _FormularioMetaState();
}

class _FormularioMetaState extends State<_FormularioMeta> {
  late final TextEditingController _nombre;
  late final TextEditingController _objetivo;
  late final TextEditingController _ahorrado;
  late String _icono;
  DateTime? _fecha;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final m = widget.meta;
    _nombre = TextEditingController(text: m?.nombre ?? '');
    _objetivo = TextEditingController(text: m == null ? '' : _numeroComoTexto(m.objetivo));
    _ahorrado = TextEditingController(text: m == null || m.ahorrado == 0 ? '' : _numeroComoTexto(m.ahorrado));
    _icono = m?.icono ?? 'ahorro';
    _fecha = m?.fechaLimite;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _objetivo.dispose();
    _ahorrado.dispose();
    super.dispose();
  }

  InputDecoration _decoracion(String hint, IconData icono) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.secundario, fontSize: 14),
      prefixIcon: Icon(icono, size: 20, color: context.secundario),
      filled: true,
      fillColor: context.suave,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
    );
  }

  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6, top: 14),
        child: Text(texto, style: TextStyle(fontSize: 12, color: context.secundario, fontWeight: FontWeight.w500)),
      );

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day);
    final actual = _fecha;
    final elegido = await showDatePicker(
      context: context,
      initialDate: actual ?? inicio.add(const Duration(days: 30)),
      firstDate: (actual != null && actual.isBefore(inicio)) ? actual : inicio,
      lastDate: inicio.add(const Duration(days: 3650)),
    );
    if (elegido != null && mounted) setState(() => _fecha = elegido);
  }

  Future<void> _guardar() async {
    final nombre = _nombre.text.trim();
    final objetivo = double.tryParse(_objetivo.text.trim()) ?? 0;
    final ahorrado = double.tryParse(_ahorrado.text.trim()) ?? 0;
    if (nombre.isEmpty) {
      setState(() => _error = 'Escribe un nombre para tu meta.');
      return;
    }
    if (objetivo <= 0) {
      setState(() => _error = 'Escribe cuánto quieres ahorrar.');
      return;
    }

    setState(() {
      _error = null;
      _guardando = true;
    });

    final previa = widget.meta;
    final meta = Meta(
      id: previa?.id ?? const Uuid().v4(),
      nombre: nombre,
      icono: _icono,
      objetivo: objetivo,
      ahorrado: ahorrado,
      fechaLimite: _fecha,
    );

    final error = await context.read<MetasProvider>().guardar(meta, nueva: previa == null);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _error = error;
        _guardando = false;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.meta != null;
    final estiloTexto = TextStyle(color: context.titulo, fontSize: 14);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            Text(editando ? 'Editar meta' : 'Nueva meta',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
            _etiqueta('Nombre de la meta'),
            TextField(
              controller: _nombre,
              style: estiloTexto,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 60,
              decoration: _decoracion('Ej. Viaje a la playa', Icons.flag_outlined).copyWith(counterText: ''),
            ),
            _etiqueta('¿Cuánto quieres ahorrar?'),
            TextField(
              controller: _objetivo,
              style: estiloTexto,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_FormatoDinero()],
              decoration: _decoracion('0.00', Icons.payments_outlined),
            ),
            _etiqueta('Ya tengo ahorrado (opcional)'),
            TextField(
              controller: _ahorrado,
              style: estiloTexto,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_FormatoDinero()],
              decoration: _decoracion('0.00', Icons.savings_outlined),
            ),
            _etiqueta('Fecha límite (opcional)'),
            GestureDetector(
              onTap: _elegirFecha,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(30)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 18, color: context.secundario),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _fecha == null ? 'Sin fecha límite' : _fechaLarga(_fecha!),
                        style: TextStyle(fontSize: 14, color: _fecha == null ? context.secundario : context.titulo),
                      ),
                    ),
                    if (_fecha != null)
                      GestureDetector(
                        onTap: () => setState(() => _fecha = null),
                        child: Icon(Icons.close, size: 18, color: context.secundario),
                      ),
                  ],
                ),
              ),
            ),
            _etiqueta('Ícono'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in iconosMeta.entries)
                  GestureDetector(
                    onTap: () => setState(() => _icono = e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _icono == e.key ? AppColors.primary : context.suave,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(e.value, size: 22, color: _icono == e.key ? Colors.white : AppColors.primary),
                    ),
                  ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(_error!, style: TextStyle(fontSize: 13, color: AppColors.gastoColor)),
              ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: _guardando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Text(editando ? 'Guardar cambios' : 'Crear meta',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}