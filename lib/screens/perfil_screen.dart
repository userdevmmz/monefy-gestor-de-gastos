import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/finanzas.dart';
import '../core/monedas.dart';
import '../core/page_transitions.dart';
import '../models/categoria.dart';
import '../providers/metas_provider.dart';
import '../providers/moneda_provider.dart';
import '../providers/presupuestos_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transacciones_provider.dart';
import '../providers/usuario_provider.dart';
import '../services/auth_service.dart';
import '../widgets/selector_moneda.dart';
import 'alertas_screen.dart';
import 'metas_screen.dart';
import 'reporte_screen.dart';
import '../core/navegacion.dart';


class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<ThemeProvider>();
    final usuario = context.watch<UsuarioProvider>();
    final trans = context.watch<TransaccionesProvider>();
    final pres = context.watch<PresupuestosProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final superficie = esOscuro ? AppColors.surfaceDark : Colors.white;

    final gastosMes = ResumenMes(trans.transacciones, DateTime.now()).gastosPorCategoria;
    final conTope = categoriasGasto.where((c) => pres.limitePara(c.id) > 0).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const BotonAtras(),
        title: const Text('Perfil y configuración', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('Tu perfil',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Personaliza tu espacio financiero.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
            const SizedBox(height: 18),
            _tarjetaUsuario(context, superficie, usuario),
            const _AvisoVerificacion(),
            const SizedBox(height: 24),
            _encabezado(context, 'Apariencia',
                extra: Text('Tema visual',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary))),
            const SizedBox(height: 10),
            _tarjetaApariencia(context, superficie, tema, esOscuro),
            const SizedBox(height: 12),
            _tarjetaColor(context, superficie, tema),
            const SizedBox(height: 24),
            _encabezadoPresupuestos(context, conTope.length),
            const SizedBox(height: 10),
            _tarjetaPresupuestos(context, superficie, conTope, pres, gastosMes),
            const SizedBox(height: 24),
            _encabezado(context, 'Moneda'),
            const SizedBox(height: 10),
            _tarjetaMoneda(context, superficie),
            const SizedBox(height: 24),
            _encabezado(context, 'Metas de ahorro'),
            const SizedBox(height: 10),
            _tarjetaMetas(context, superficie),
            const SizedBox(height: 24),
            _encabezado(context, 'Avisos y reportes'),
            const SizedBox(height: 10),
            _tarjetaAvisos(context, superficie),
          ],
        ),
      ),
    );
  }

  BoxDecoration _decoracionTarjeta(Color superficie) => BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 4))],
      );

  Widget _encabezado(BuildContext context, String titulo, {Widget? extra}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
          ?extra,
        ],
      ),
    );
  }

  Widget _iconoCaja(IconData icono, {Color? fondo, Color? color, double size = 40}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: fondo ?? AppColors.primarySoft, borderRadius: BorderRadius.circular(size * 0.35)),
      child: Icon(icono, size: size * 0.5, color: color ?? AppColors.primary),
    );
  }

  String _iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return 'U';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes[1][0]).toUpperCase();
  }

  // ---------- Usuario ----------

  Widget _tarjetaUsuario(BuildContext context, Color superficie, UsuarioProvider usuario) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(superficie),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(18)),
            child: Center(
              child: Text(_iniciales(usuario.nombre),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(usuario.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(usuario.correo.isNotEmpty ? usuario.correo : 'Sin correo registrado',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: context.secundario),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (v) {
              switch (v) {
                case 'datos':
                  _editarDatos(context);
                  break;
                case 'clave':
                  _cambiarContrasena(context);
                  break;
                case 'salir':
                  _cerrarSesion(context);
                  break;
                case 'borrar':
                  _confirmarEliminarTodo(context);
                  break;
                case 'cuenta':
                  _eliminarCuenta(context);
                  break;
              }
            },
            itemBuilder: (_) => [
              _itemMenu('datos', Icons.person_outline, 'Editar datos personales'),
              _itemMenu('clave', Icons.lock_outline, 'Cambiar contraseña'),
              _itemMenu('salir', Icons.logout, 'Cerrar sesión'),
              const PopupMenuDivider(),
              _itemMenu('borrar', Icons.delete_outline, 'Eliminar todos mis datos', color: AppColors.gastoColor),
              _itemMenu('cuenta', Icons.person_remove_outlined, 'Eliminar mi cuenta', color: AppColors.gastoColor),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _itemMenu(String valor, IconData icono, String texto, {Color? color}) {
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

  void _editarDatos(BuildContext context) {
    final usuario = context.read<UsuarioProvider>();
    final mensajero = ScaffoldMessenger.of(context);
    final nombreCtrl = TextEditingController(text: usuario.nombre);
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Editar datos personales'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text('Nombre',
                    style: TextStyle(fontSize: 12, color: ctx.secundario, fontWeight: FontWeight.w500)),
              ),
              TextField(
                controller: nombreCtrl,
                autofocus: true,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Tu nombre',
                  prefixIcon: Icon(Icons.person_outline),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text('Correo electrónico',
                    style: TextStyle(fontSize: 12, color: ctx.secundario, fontWeight: FontWeight.w500)),
              ),
              TextField(
                controller: TextEditingController(text: usuario.correo),
                enabled: false,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(error!, style: const TextStyle(color: AppColors.gastoColor, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              onPressed: () {
                final nombre = nombreCtrl.text.trim();
                if (nombre.isEmpty) {
                  setLocal(() => error = 'Escribe tu nombre.');
                  return;
                }
                usuario.actualizarNombre(nombre);
                Navigator.pop(ctx);
                mensajero.showSnackBar(const SnackBar(content: Text('Datos actualizados')));
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  void _cambiarContrasena(BuildContext context) {
    final mensajero = ScaffoldMessenger.of(context);
    final actualCtrl = TextEditingController();
    final nuevaCtrl = TextEditingController();
    final confirmarCtrl = TextEditingController();
    bool verActual = false;
    bool verNueva = false;
    bool cargando = false;
    String? error;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Widget campo(String etiqueta, TextEditingController c, bool visible, VoidCallback alternar) {
            return TextField(
              controller: c,
              obscureText: !visible,
              enabled: !cargando,
              decoration: InputDecoration(
                labelText: etiqueta,
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(visible ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                  onPressed: alternar,
                ),
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Cambiar contraseña'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  campo('Contraseña actual', actualCtrl, verActual, () => setLocal(() => verActual = !verActual)),
                  const SizedBox(height: 12),
                  campo('Nueva contraseña', nuevaCtrl, verNueva, () => setLocal(() => verNueva = !verNueva)),
                  const SizedBox(height: 12),
                  campo('Confirmar nueva contraseña', confirmarCtrl, verNueva,
                      () => setLocal(() => verNueva = !verNueva)),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(error!, style: const TextStyle(color: AppColors.gastoColor, fontSize: 12)),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: cargando ? null : () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                onPressed: cargando
                    ? null
                    : () async {
                        if (actualCtrl.text.isEmpty) {
                          setLocal(() => error = 'Escribe tu contraseña actual.');
                          return;
                        }
                        if (nuevaCtrl.text.length < AuthService.minimoContrasena) {
                          setLocal(() =>
                              error = 'La nueva contraseña debe tener al menos ${AuthService.minimoContrasena} caracteres.');
                          return;
                        }
                        if (nuevaCtrl.text == actualCtrl.text) {
                          setLocal(() => error = 'La nueva contraseña debe ser distinta a la actual.');
                          return;
                        }
                        if (nuevaCtrl.text != confirmarCtrl.text) {
                          setLocal(() => error = 'Las contraseñas no coinciden.');
                          return;
                        }
                        setLocal(() {
                          cargando = true;
                          error = null;
                        });
                        try {
                          await AuthService.cambiarContrasena(actual: actualCtrl.text, nueva: nuevaCtrl.text);
                          if (ctx.mounted) Navigator.pop(ctx);
                          mensajero.showSnackBar(const SnackBar(content: Text('Contraseña actualizada')));
                        } catch (e) {
                          if (ctx.mounted) {
                            setLocal(() {
                              cargando = false;
                              error = AuthService.mensajeError(e, reautenticando: true);
                            });
                          }
                        }
                      },
                child: cargando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    Navigator.of(context).popUntil((route) => route.isFirst);
    await AuthService.salir();
  }

  void _confirmarEliminarTodo(BuildContext context) {
    final trans = context.read<TransaccionesProvider>();
    final pres = context.read<PresupuestosProvider>();
    final metas = context.read<MetasProvider>();
    final mensajero = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar todos tus datos?'),
        content: const Text(
            'Esta acción borrará todos tus movimientos, tus topes de presupuesto y tus metas de ahorro. Tu cuenta seguirá activa. No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gastoColor, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await trans.eliminarTodo();
                await pres.eliminarTodo();
                await metas.eliminarTodo();
                mensajero.showSnackBar(const SnackBar(content: Text('Tus datos fueron eliminados')));
              } catch (e) {
                mensajero.showSnackBar(SnackBar(content: Text(AuthService.mensajeError(e))));
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _eliminarCuenta(BuildContext context) {
    final mensajero = ScaffoldMessenger.of(context);
    final claveCtrl = TextEditingController();
    bool ver = false;
    bool cargando = false;
    String? error;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('¿Eliminar tu cuenta?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Se borrarán tu cuenta y todos tus datos de forma permanente. Para confirmar, escribe tu contraseña.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: claveCtrl,
                  obscureText: !ver,
                  enabled: !cargando,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(ver ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                      onPressed: () => setLocal(() => ver = !ver),
                    ),
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(error!, style: const TextStyle(color: AppColors.gastoColor, fontSize: 12)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: cargando ? null : () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.gastoColor, foregroundColor: Colors.white),
              onPressed: cargando
                  ? null
                  : () async {
                      if (claveCtrl.text.isEmpty) {
                        setLocal(() => error = 'Escribe tu contraseña.');
                        return;
                      }
                      setLocal(() {
                        cargando = true;
                        error = null;
                      });
                      try {
                        await AuthService.eliminarCuenta(claveCtrl.text);
                        if (ctx.mounted) Navigator.of(ctx).popUntil((route) => route.isFirst);
                        mensajero.showSnackBar(const SnackBar(content: Text('Tu cuenta fue eliminada')));
                      } catch (e) {
                        if (ctx.mounted) {
                          setLocal(() {
                            cargando = false;
                            error = AuthService.mensajeError(e, reautenticando: true);
                          });
                        }
                      }
                    },
              child: cargando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Eliminar cuenta'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Apariencia ----------

  Widget _tarjetaApariencia(BuildContext context, Color superficie, ThemeProvider tema, bool esOscuro) {
    final esSistema = tema.modo == ThemeMode.system;
    final fondoPildora = esOscuro ? const Color(0xFF3A3A40) : const Color(0xFFF4F3F8);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(superficie),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconoCaja(Icons.dark_mode_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Modo oscuro',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(esSistema ? 'Siguiendo el tema del sistema' : 'Cambia entre claro y oscuro',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => tema.cambiarModo(esOscuro ? ThemeMode.light : ThemeMode.dark),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                  decoration: BoxDecoration(color: fondoPildora, borderRadius: BorderRadius.circular(30)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(esOscuro ? 'Activado' : 'Desactivado',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600, color: context.secundario)),
                      const SizedBox(width: 8),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(color: superficie, shape: BoxShape.circle),
                        child: Icon(esOscuro ? Icons.dark_mode : Icons.light_mode,
                            size: 14, color: context.secundario),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (!esSistema)
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 4),
              child: GestureDetector(
                onTap: () => tema.cambiarModo(ThemeMode.system),
                child: Text('Usar el tema del sistema',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ),
        ],
      ),
    );
  }

  // ---------- Color de la app ----------

  Widget _tarjetaColor(BuildContext context, Color superficie, ThemeProvider tema) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(superficie),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Color de $nombreApp',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              Text(tema.acento.nombre,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.titulo)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < AppColors.acentos.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _opcionColor(context, tema, AppColors.acentos[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _opcionColor(BuildContext context, ThemeProvider tema, AcentoColor a) {
    final sel = tema.acento.id == a.id;
    final fondoSel = context.oscuro ? a.primary.withValues(alpha: 0.28) : a.soft;
    return GestureDetector(
      onTap: () => tema.cambiarAcento(a),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: sel ? fondoSel : context.suave,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? a.primary.withValues(alpha: 0.35) : Colors.transparent, width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: a.primary, shape: BoxShape.circle),
              child: sel ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
            ),
            const SizedBox(height: 8),
            Text(a.corto,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: sel ? (context.oscuro ? Colors.white : a.primary) : context.secundario)),
          ],
        ),
      ),
    );
  }

  // ---------- Presupuestos ----------

  Widget _encabezadoPresupuestos(BuildContext context, int cantidad) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text('Presupuestos por categoría',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
          if (cantidad > 0) ...[
            const SizedBox(width: 8),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
              child: Text('$cantidad',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ),
          ],
          const Spacer(),
          GestureDetector(
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _AjustarTopesSheet(),
            ),
            child: Row(
              children: [
                Text('Ajustar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                SizedBox(width: 2),
                Icon(Icons.tune, size: 14, color: AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaPresupuestos(BuildContext context, Color superficie, List<Categoria> conTope,
      PresupuestosProvider pres, Map<String, double> gastosMes) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(superficie),
      child: conTope.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Aún no defines topes. Toca "Ajustar" para ponerle un límite mensual a una categoría.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.4),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < conTope.length; i++) ...[
                  if (i > 0) const Divider(height: 28),
                  _filaPresupuesto(context, conTope[i], gastosMes[conTope[i].id] ?? 0, pres.limitePara(conTope[i].id)),
                ],
              ],
            ),
    );
  }

  Widget _filaPresupuesto(BuildContext context, Categoria cat, double usado, double limite) {
    final excedido = usado > limite;
    final p = limite > 0 ? usado / limite : 0.0;
    final cerca = !excedido && p >= 0.8;
    final colorBarra = excedido ? AppColors.gastoColor : (cerca ? const Color(0xFFF59E0B) : AppColors.primary);
    final colorEstado = excedido ? AppColors.gastoColor : (cerca ? const Color(0xFFB45309) : AppColors.primary);
    final estado = excedido ? 'Excedido por ${dineroM(usado - limite)}' : 'Quedan ${dineroM(limite - usado)}';

    return Column(
      children: [
        Row(
          children: [
            _iconoCaja(cat.icono, fondo: cat.colorFondo, color: cat.colorIcono, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Text(cat.nombre,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            GestureDetector(
              onTap: () => _editarTope(context, cat.id, cat.nombre),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(20)),
                child: Text('Tope ${dineroM(limite)}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${dineroM(usado)} usados',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: excedido ? AppColors.gastoColor : Theme.of(context).textTheme.bodyMedium?.color)),
            Row(
              children: [
                if (excedido) ...[
                  const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.gastoColor),
                  const SizedBox(width: 4),
                ],
                Text(estado, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: colorEstado)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: p.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: context.suave,
            valueColor: AlwaysStoppedAnimation(colorBarra),
          ),
        ),
      ],
    );
  }

  // ---------- Avisos y reportes ----------
  Widget _tarjetaMoneda(BuildContext context, Color superficie) {
    final moneda = context.watch<MonedaProvider>().actual;
    return GestureDetector(
      onTap: () => mostrarSelectorMoneda(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _decoracionTarjeta(superficie),
        child: Row(
          children: [
            _iconoCaja(Icons.payments_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Moneda',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${moneda.nombre} (${moneda.codigo})',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(30)),
              child: Text('Cambiar',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaMetas(BuildContext context, Color superficie) {
    final metas = context.watch<MetasProvider>().metas;
    final cumplidas = metas.where((m) => m.cumplida).length;
    final texto = metas.isEmpty
        ? 'Crea tu primera meta de ahorro'
        : '${metas.length} ${metas.length == 1 ? 'meta' : 'metas'} · $cumplidas cumplidas';

    return GestureDetector(
      onTap: () => Navigator.push(context, rutaConTransicion(const MetasScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _decoracionTarjeta(superficie),
        child: Row(
          children: [
            _iconoCaja(Icons.savings_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mis metas',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(texto, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(30)),
              child: Text('Ver metas',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }



  Widget _tarjetaAvisos(BuildContext context, Color superficie) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(superficie),
      child: Column(
        children: [
          Row(
            children: [
              _iconoCaja(Icons.notifications_active_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alertas de presupuesto',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('Avisan al llegar al 80% y al 100%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(context, rutaConTransicion(const AlertasScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(30)),
                  child: Text('Ver alertas',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () => Navigator.push(context, rutaConTransicion(const ReporteScreen())),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.description_outlined, size: 22),
                  SizedBox(width: 10),
                  Text('Exportar resumen', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  SizedBox(width: 8),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, size: 13, color: context.secundario),
              const SizedBox(width: 6),
              Text('Verás un reporte con tu diagnóstico del mes',
                  style: TextStyle(fontSize: 11, color: context.secundario)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Editor de tope (diálogo) ----------

void _editarTope(BuildContext context, String categoriaId, String nombre) {
  final pres = context.read<PresupuestosProvider>();
  final actual = pres.limitePara(categoriaId);
  final controller = TextEditingController(text: actual > 0 ? actual.toStringAsFixed(0) : '');

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Tope para $nombre'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(hintText: 'Ej. 3000', prefixText: '${Moneda.actual.simbolo} '),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        if (actual > 0)
          TextButton(
            onPressed: () {
              pres.establecerLimite(categoriaId, 0);
              Navigator.pop(ctx);
            },
            child: const Text('Quitar tope', style: TextStyle(color: AppColors.gastoColor)),
          ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          onPressed: () {
            final valor = double.tryParse(controller.text.trim()) ?? 0;
            pres.establecerLimite(categoriaId, valor < 0 ? 0 : valor);
            Navigator.pop(ctx);
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}

// ---------- Hoja "Ajustar topes" ----------

class _AjustarTopesSheet extends StatelessWidget {
  const _AjustarTopesSheet();

  @override
  Widget build(BuildContext context) {
    final pres = context.watch<PresupuestosProvider>();
    final esOscuro = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      decoration: BoxDecoration(
        color: esOscuro ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ajustar topes',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Toca una categoría para definir su tope mensual',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12)),
            const SizedBox(height: 10),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: categoriasGasto.map((cat) {
                  final limite = pres.limitePara(cat.id);
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _editarTope(context, cat.id, cat.nombre),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(color: cat.colorFondo, shape: BoxShape.circle),
                            child: Icon(cat.icono, size: 17, color: cat.colorIcono),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(cat.nombre,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: limite > 0 ? AppColors.primarySoft : context.suave,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(limite > 0 ? 'Tope ${dineroM(limite)}' : 'Sin tope',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: limite > 0 ? AppColors.primary : context.secundario)),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso que aparece solo mientras el correo del usuario no esté verificado.
class _AvisoVerificacion extends StatefulWidget {
  const _AvisoVerificacion();

  @override
  State<_AvisoVerificacion> createState() => _AvisoVerificacionState();
}

class _AvisoVerificacionState extends State<_AvisoVerificacion> {
  bool _ocupado = false;

  Future<void> _reenviar() async {
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _ocupado = true);
    try {
      await AuthService.reenviarVerificacion();
      mensajero.showSnackBar(
        const SnackBar(content: Text('Te enviamos el correo de verificación. Revisa también Spam.')),
      );
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(AuthService.mensajeError(e))));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _yaVerifique() async {
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _ocupado = true);
    try {
      final ok = await AuthService.refrescarVerificacion();
      if (!ok) {
        mensajero.showSnackBar(
          const SnackBar(content: Text('Todavía no aparece verificado. Abre el enlace del correo e inténtalo otra vez.')),
        );
      }
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(AuthService.mensajeError(e))));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) {
    if (AuthService.correoVerificado) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.mark_email_unread_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Verifica tu correo',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.titulo)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Te enviamos un enlace. Ábrelo para proteger tu cuenta.',
                style: TextStyle(fontSize: 12, color: context.secundario)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                TextButton(onPressed: _ocupado ? null : _reenviar, child: const Text('Reenviar correo')),
                TextButton(onPressed: _ocupado ? null : _yaVerifique, child: const Text('Ya lo verifiqué')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}