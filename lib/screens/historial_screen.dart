import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/monedas.dart';
import '../models/categoria.dart';
import '../models/transaccion.dart';
import '../providers/transacciones_provider.dart';
import '../core/navegacion.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  String filtro = 'todos';
  String busqueda = '';
  DateTime mesActual = DateTime(DateTime.now().year, DateTime.now().month);
  Transaccion? _eliminada;
  Timer? _temporizador;

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
  bool get _esMesActual {
    final ahora = DateTime.now();
    return mesActual.year == ahora.year && mesActual.month == ahora.month;
  }

  @override
  Widget build(BuildContext context) {
    final trans = context.watch<TransaccionesProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;

    final resumen = ResumenMes(trans.transacciones, mesActual);
    final delMes = [...resumen.movimientos]..sort((a, b) => b.fecha.compareTo(a.fecha));

    var lista = delMes;
    if (filtro == 'gasto') {
      lista = lista.where((t) => t.tipo == TipoTransaccion.gasto).toList();
    } else if (filtro == 'ingreso') {
      lista = lista.where((t) => t.tipo == TipoTransaccion.ingreso).toList();
    }
    if (busqueda.trim().isNotEmpty) {
      final q = busqueda.trim().toLowerCase();
      lista = lista.where((t) {
        final cat = categoriaPorId(t.categoriaId);
        return '${t.nota ?? ''} ${cat.nombre}'.toLowerCase().contains(q);
      }).toList();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const BotonAtras(),
        title: const Text('Historial de movimientos', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _selectorMes(context, superficie),
            const SizedBox(height: 14),
            _tarjetaBalance(context, superficie, resumen),
            const SizedBox(height: 14),
            _buscador(superficie),
            const SizedBox(height: 12),
            _filtros(delMes, superficie),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                      _esMesActual
                          ? 'Este mes'
                          : nombreMes(mesActual.month)[0].toUpperCase() + nombreMes(mesActual.month).substring(1),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('${lista.length} ${lista.length == 1 ? 'operación' : 'operaciones'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (_eliminada != null) _avisoDeshacer(),
            if (lista.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    delMes.isEmpty ? 'Aún no hay movimientos este mes' : 'No se encontraron movimientos',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              ...lista.map((t) => _tarjetaMovimiento(context, superficie, t)),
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
          width: 36,
          height: 36,
          child: Icon(icono,
              size: 22,
              color: onTap == null ? AppColors.textSecondary.withValues(alpha: 0.35) : AppColors.primary),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: superficie, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          flecha(Icons.chevron_left, () => setState(() => mesActual = DateTime(mesActual.year, mesActual.month - 1))),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('${nombreMes(mesActual.month).toUpperCase()} ${mesActual.year}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
            ],
          ),
          flecha(
              Icons.chevron_right,
              _esMesActual
                  ? null
                  : () => setState(() => mesActual = DateTime(mesActual.year, mesActual.month + 1))),
        ],
      ),
    );
  }

  Widget _tarjetaBalance(BuildContext context, Color superficie, ResumenMes r) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Text('BALANCE NETO DEL PERÍODO',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, letterSpacing: 0.8)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${r.balance < 0 ? '-' : ''}${dineroM(r.balance)}',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(width: 6),
              Text(Moneda.actual.codigo,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.secundario)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _chipResumen('INGRESOS', dineroM(r.ingresos), Icons.arrow_upward,
                    const Color(0xFFE8F7F0), const Color(0xFF2E7D5A)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _chipResumen('GASTOS', dineroM(r.gastos), Icons.arrow_downward,
                    const Color(0xFFFFEDEF), const Color(0xFFC5394B)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chipResumen(String label, String valor, IconData icono, Color fondo, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icono, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 2),
          Text(valor, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _buscador(Color superficie) {
    return TextField(
      onChanged: (v) => setState(() => busqueda = v),
      decoration: InputDecoration(
        hintText: 'Buscar movimientos...',
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        fillColor: superficie,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _filtros(List<Transaccion> delMes, Color superficie) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final fondoInactivo = esOscuro ? const Color(0xFF34343A) : AppColors.primaryTint;

    Widget pill(String valor, String texto, IconData icono, Color colorIcono, {int? contador}) {
      final activo = filtro == valor;
      return GestureDetector(
        onTap: () => setState(() => filtro = valor),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: activo ? AppColors.primary : fondoInactivo,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 15, color: activo ? Colors.white : colorIcono),
              const SizedBox(width: 6),
              Text(texto,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: activo ? Colors.white : context.titulo)),
              if (contador != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: activo ? Colors.white.withValues(alpha: 0.2) : context.superficie,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$contador',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: activo ? Colors.white : context.secundario)),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          pill('todos', 'Todos', Icons.layers_outlined, AppColors.primary, contador: delMes.length),
          const SizedBox(width: 8),
          pill('gasto', 'Gastos', Icons.arrow_downward, const Color(0xFFE8527A)),
          const SizedBox(width: 8),
          pill('ingreso', 'Ingresos', Icons.arrow_upward, const Color(0xFF2E9E6B)),
        ],
      ),
    );
  }

  Widget _tarjetaMovimiento(BuildContext context, Color superficie, Transaccion t) {
    final cat = categoriaPorId(t.categoriaId);
    final esGasto = t.tipo == TipoTransaccion.gasto;
    final colorMonto = esGasto
        ? (Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textTitle)
        : const Color(0xFF2E7D5A);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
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
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${cat.nombre} · ${_fechaCorta(t.fecha)}',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${esGasto ? '-' : '+'}${dineroM(t.monto)}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: colorMonto)),
              if (t.esConvertido)
                Text('${t.montoOriginal!.toStringAsFixed(2)} ${t.monedaOriginal}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
            ],
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _eliminarConDeshacer(t),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.delete_outline, size: 19, color: Color(0xFFC5394B)),
            ),
          ),
        ],
      ),
    );
  }

  String _fechaCorta(DateTime f) {
    final hora = '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
    final ahora = DateTime.now();
    final esHoy = f.year == ahora.year && f.month == ahora.month && f.day == ahora.day;
    if (esHoy) return hora;
    return '${f.day} ${nombreMes(f.month).substring(0, 3)} · $hora';
  }

    void _eliminarConDeshacer(Transaccion t) {
    context.read<TransaccionesProvider>().eliminar(t.id);
    _temporizador?.cancel();
    setState(() => _eliminada = t);
    _temporizador = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _eliminada = null);
    });
  }

  void _deshacerEliminar() {
    final t = _eliminada;
    if (t == null) return;
    _temporizador?.cancel();
    context.read<TransaccionesProvider>().agregar(t);
    setState(() => _eliminada = null);
  }

  Widget _avisoDeshacer() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.delete_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Movimiento eliminado',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ),
                    TextButton.icon(
            onPressed: _deshacerEliminar,
            icon: const Icon(Icons.undo, size: 16),
            label: const Text('Deshacer', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}