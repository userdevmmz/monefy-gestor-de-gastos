import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/monedas.dart';
import '../models/categoria.dart';
import '../models/transaccion.dart';
import '../providers/conversion_provider.dart';
import '../providers/transacciones_provider.dart';

class RegistrarScreen extends StatefulWidget {
  final TipoTransaccion tipoInicial;
  const RegistrarScreen({super.key, this.tipoInicial = TipoTransaccion.gasto});

  @override
  State<RegistrarScreen> createState() => _RegistrarScreenState();
}

class _RegistrarScreenState extends State<RegistrarScreen> {
  late TipoTransaccion tipo;
  late String categoriaId;
  late DateTime fecha;
  String montoRaw = '';
  bool _exito = false;
  bool _guardando = false;
  String? _monedaGasto; // null = la moneda principal de la app
  final notaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    tipo = widget.tipoInicial;
    categoriaId = categorias.first.id;
    final ahora = DateTime.now();
    fecha = DateTime(ahora.year, ahora.month, ahora.day);
  }

  @override
  void dispose() {
    notaController.dispose();
    super.dispose();
  }

  bool get _esGasto => tipo == TipoTransaccion.gasto;

  static const _codigos = ['MXN', 'USD', 'EUR', 'GBP', 'COP', 'ARS', 'CLP', 'PEN', 'BRL', 'UYU'];
  static const _simbolos = {
    'MXN': '\$',
    'USD': 'US\$',
    'EUR': '€',
    'GBP': '£',
    'COP': '\$',
    'ARS': '\$',
    'CLP': '\$',
    'PEN': 'S/',
    'BRL': 'R\$',
    'UYU': '\$U',
  };

  String get _monedaSel => _monedaGasto ?? Moneda.actual.codigo;
  bool get _esOtraMoneda => _monedaSel != Moneda.actual.codigo;
  String get _simboloSel => _esOtraMoneda ? (_simbolos[_monedaSel] ?? _monedaSel) : Moneda.actual.simbolo;

  List<Categoria> get categorias => _esGasto ? categoriasGasto : categoriasIngreso;

  double get _monto => double.tryParse(montoRaw) ?? 0;

  bool get _oscuro => Theme.of(context).brightness == Brightness.dark;
  Color get _superficie => _oscuro ? AppColors.surfaceDark : Colors.white;
  Color get _suave => _oscuro ? const Color(0xFF34343A) : const Color(0xFFF4F3F8);
  Color get _texto => Theme.of(context).textTheme.bodyMedium?.color ?? AppColors.textTitle;
  Color get _sec => Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textSecondary;

  String get etiquetaFecha {
    final ahora = DateTime.now();
    final esHoy = fecha.year == ahora.year && fecha.month == ahora.month && fecha.day == ahora.day;
    final m = nombreMes(fecha.month).substring(0, 3);
    final texto = '${fecha.day} ${m[0].toUpperCase()}${m.substring(1)}';
    return esHoy ? 'Hoy, $texto' : texto;
  }

  String get montoFormateado {
    final mo = Moneda.actual;
    if (montoRaw.isEmpty) return '0${mo.decimal}00';
    final partes = montoRaw.split('.');
    final entero = partes[0].isEmpty ? '0' : partes[0];
    final conMiles = entero.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => mo.miles);
    return partes.length > 1 ? '$conMiles${mo.decimal}${partes[1]}' : conMiles;
  }

  void _presionarTecla(String valor) {
    setState(() {
      if (valor == 'back') {
        if (montoRaw.isNotEmpty) montoRaw = montoRaw.substring(0, montoRaw.length - 1);
        return;
      }
      if (valor == '.') {
        if (!montoRaw.contains('.')) montoRaw = montoRaw.isEmpty ? '0.' : '$montoRaw.';
        return;
      }
      if (montoRaw.contains('.') && montoRaw.split('.')[1].length >= 2) return;
      if (montoRaw.length >= 9) return;
      montoRaw = montoRaw == '0' ? valor : montoRaw + valor;
    });
  }

  void _cambiarTipo(TipoTransaccion nuevo) {
    if (nuevo == tipo) return;
    setState(() {
      tipo = nuevo;
      categoriaId = categorias.first.id;
    });
  }

  Future<void> _elegirFecha() async {
    final elegido = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (elegido != null && mounted) {
      setState(() => fecha = elegido);
    }
  }
  Future<void> _editarMonto() async {
    final c = TextEditingController(text: montoRaw);
    c.selection = TextSelection.collapsed(offset: c.text.length);
    final nuevo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Escribe el monto'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}[.,]?\d{0,2}'))],
          decoration: InputDecoration(
            hintText: '0.00',
            suffixIcon: IconButton(icon: const Icon(Icons.close, size: 18), onPressed: c.clear),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Listo')),
        ],
      ),
    );
    if (nuevo == null || !mounted) return;
    final limpio = nuevo.trim().replaceAll(',', '.').replaceFirst(RegExp(r'^0+(?=\d)'), '');
    setState(() => montoRaw = double.tryParse(limpio) == null ? '' : limpio);
  }
  Future<void> _guardar() async {
    if (_exito || _guardando || _monto <= 0) return;
    final transacciones = context.read<TransaccionesProvider>();
    final conversion = context.read<ConversionProvider>();
    final mensajes = ScaffoldMessenger.of(context);

    var montoFinal = _monto;
    double? montoOriginal;
    String? monedaOriginal;
    String? monedaConvertida;
    double? tasa;

    if (_esOtraMoneda) {
      setState(() => _guardando = true);
      final r = await conversion.convertir(_monto, _monedaSel, Moneda.actual.codigo);
      if (!mounted) return;
      if (r == null || r.montoConvertido <= 0) {
        setState(() => _guardando = false);
        mensajes.showSnackBar(SnackBar(content: Text(conversion.aviso ?? 'No se pudo convertir. Inténtalo de nuevo.')));
        return;
      }
      montoFinal = r.montoConvertido;
      montoOriginal = r.montoOriginal;
      monedaOriginal = r.monedaOriginal;
      monedaConvertida = r.monedaConvertida;
      tasa = r.tasa;
    }

    final ahora = DateTime.now();
    transacciones.agregar(Transaccion(
      id: const Uuid().v4(),
      monto: montoFinal,
      tipo: tipo,
      categoriaId: categoriaId,
      fecha: DateTime(fecha.year, fecha.month, fecha.day, ahora.hour, ahora.minute),
      nota: notaController.text.trim(),
      montoOriginal: montoOriginal,
      monedaOriginal: monedaOriginal,
      monedaConvertida: monedaConvertida,
      tasaCambio: tasa,
    ));
    setState(() {
      _guardando = false;
      _exito = true;
    });
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _esGasto ? 'Registrar Gasto' : 'Registrar Ingresos',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              _filaSuperior(),
              const SizedBox(height: 14),
              GestureDetector(onTap: _editarMonto, child: _tarjetaMonto()),
              _avisoConversion(),
              const SizedBox(height: 16),
              _categoriasGrid(),
              const SizedBox(height: 12),
              _campoNota(),
              const SizedBox(height: 14),
              _teclado(),
              const SizedBox(height: 16),
              _botonGuardar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filaSuperior() {
    final fondoSeg = _oscuro ? const Color(0xFF3A3A40) : const Color(0xFFEEEDF2);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: fondoSeg, borderRadius: BorderRadius.circular(30)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _segmento('Gasto', Icons.arrow_downward, TipoTransaccion.gasto),
              _segmento('Ingreso', Icons.arrow_upward, TipoTransaccion.ingreso),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: GestureDetector(
            onTap: _elegirFecha,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: _suave, borderRadius: BorderRadius.circular(30)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      etiquetaFecha,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _texto),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.expand_more, size: 16, color: _sec),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _segmento(String texto, IconData icono, TipoTransaccion valor) {
    final activo = tipo == valor;
    return GestureDetector(
      onTap: () => _cambiarTipo(valor),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: activo ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 16, color: activo ? Colors.white : _sec),
            const SizedBox(width: 6),
            Text(
              texto,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: activo ? Colors.white : _sec),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaMonto() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: _superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(
            'MONTO A REGISTRAR',
            style: TextStyle(fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w600, color: _sec),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_simboloSel, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    montoFormateado,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      color: _esGasto ? _texto : AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PopupMenuButton<String>(
                  tooltip: 'Moneda de este movimiento',
                  initialValue: _monedaSel,
                  onSelected: (v) => setState(() => _monedaGasto = v == Moneda.actual.codigo ? null : v),
                  itemBuilder: (_) => [
                    for (final c in _codigos) PopupMenuItem<String>(value: c, child: Text(c)),
                  ],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_monedaSel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _sec)),
                      Icon(Icons.arrow_drop_down, size: 18, color: _sec),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avisoConversion() {
    if (!_esOtraMoneda) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text('Se convertirá a ${Moneda.actual.codigo} al guardar',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _sec)),
    );
  }

  Widget _categoriasGrid() {
    final lista = categorias;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'CATEGORÍA',
            style: TextStyle(fontSize: 11, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: _sec),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lista.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: _esGasto ? 1.4 : 1.25,
          ),
          itemBuilder: (context, i) {
            final cat = lista[i];
            final sel = categoriaId == cat.id;
            return _esGasto ? _celdaGasto(cat, sel) : _celdaIngreso(cat, sel);
          },
        ),
      ],
    );
  }

  Widget _celdaGasto(Categoria cat, bool sel) {
    return GestureDetector(
      onTap: () => setState(() => categoriaId = cat.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: sel ? (_oscuro ? AppColors.primary.withValues(alpha: 0.35) : AppColors.primarySoft) : _suave,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: _superficie, shape: BoxShape.circle),
                    child: Icon(cat.icono, size: 18, color: sel ? AppColors.primary : _sec),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      cat.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: _texto),
                    ),
                  ),
                ],
              ),
            ),
            if (sel)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 11, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _celdaIngreso(Categoria cat, bool sel) {
    return GestureDetector(
      onTap: () => setState(() => categoriaId = cat.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: sel ? (_oscuro ? AppColors.primary.withValues(alpha: 0.35) : AppColors.primarySoft) : _superficie,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: sel ? 0.12 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: sel ? AppColors.primary : _suave, shape: BoxShape.circle),
                    child: Icon(cat.icono, size: 20, color: sel ? Colors.white : AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      cat.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: _texto),
                    ),
                  ),
                ],
              ),
            ),
            if (sel)
              Positioned(
                top: 8,
                right: 8,
                child: Icon(Icons.check_circle, size: 16, color: AppColors.primary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _campoNota() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _superficie,
        borderRadius: BorderRadius.circular(_esGasto ? 18 : 30),
      ),
      child: Row(
        children: [
          Icon(_esGasto ? Icons.edit_outlined : Icons.edit_note, size: 20, color: _sec),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: notaController,
              style: TextStyle(fontSize: 14, color: _texto),
              decoration: InputDecoration(
                hintText: _esGasto ? 'Ej. Almuerzo de trabajo / Supermercado' : 'Ej. Sueldo quincenal / Depósito nómina',
                border: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _teclado() {
    const filas = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'back'],
    ];
    return Container(
      padding: EdgeInsets.all(_esGasto ? 12 : 0),
      decoration: BoxDecoration(
        color: _esGasto ? _suave : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          for (var i = 0; i < filas.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: Row(
                children: [
                  for (var j = 0; j < 3; j++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: j == 0 ? 0 : 8),
                        child: _tecla(filas[i][j]),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tecla(String t) {
    final radio = BorderRadius.circular(_esGasto ? 16 : 22);
    return SizedBox(
      height: 48,
      child: Material(
        color: _superficie,
        elevation: _esGasto ? 0 : 1,
        shadowColor: AppColors.primary.withValues(alpha: 0.25),
        borderRadius: radio,
        child: InkWell(
          borderRadius: radio,
          onTap: () => _presionarTecla(t),
          onLongPress: t == 'back' ? () => setState(() => montoRaw = '') : null,
          child: Center(
            child: t == 'back'
                ? Icon(Icons.backspace_outlined, size: 20, color: _esGasto ? _texto : _sec)
                : Text(t, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: _texto)),
          ),
        ),
      ),
    );
  }

  Widget _botonGuardar() {
    final texto = _exito ? '¡Registrado con éxito!' : (_esGasto ? 'Guardar gasto' : 'Guardar ingreso');
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _exito || _guardando ? () {} : (_monto > 0 ? _guardar : null),
        style: ElevatedButton.styleFrom(
          backgroundColor: _exito ? const Color(0xFF27784E) : AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_exito ? Icons.check : Icons.check_circle_outline, size: 20),
            const SizedBox(width: 8),
            Text(texto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}