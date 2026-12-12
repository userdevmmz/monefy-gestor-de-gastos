import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/analytics_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool mostrandoLogin = true;
  bool passwordVisible = false;
  bool _cargando = false;
  final nombreController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    nombreController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Transform.translate(
                  offset: const Offset(0, -24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: context.superficie,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildTabs(),
                        const SizedBox(height: 24),
                        _buildForm(),
                      ],
                    ),
                  ),
                ),
              ),
              _buildPieCambioModo(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: context.oscuro
              ? const [Color(0xFF2E2750), Color(0x802E2750), AppColors.backgroundDark]
              : [AppColors.primarySoft, Color(0x80E9DDFF), AppColors.background],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
              child: Icon(Icons.account_balance_wallet, color: AppColors.primary, size: 36),
            ),
          ),
          const SizedBox(height: 16),
          Text(nombreApp,
              style: TextStyle(color: context.titulo, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text('Control inteligente de tus finanzas',
              style: TextStyle(color: context.secundario, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(30)),
      child: Row(
        children: [
          _tabButton('Iniciar sesión', mostrandoLogin, () => setState(() => mostrandoLogin = true)),
          _tabButton('Registrarse', !mostrandoLogin, () => setState(() => mostrandoLogin = false)),
        ],
      ),
    );
  }

  Widget _tabButton(String texto, bool activo, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: activo ? context.superficie : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
            boxShadow: activo ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4)] : [],
          ),
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: activo ? AppColors.primary : context.secundario,
              fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoracion(String hint, IconData icono, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: context.secundario, fontSize: 14),
      prefixIcon: Icon(icono, size: 20, color: context.secundario),
      suffixIcon: suffix,
      filled: true,
      fillColor: context.suave,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
    );
  }

  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(texto,
            style: TextStyle(fontSize: 12, color: context.secundario, fontWeight: FontWeight.w500)),
      );

  Widget _buildForm() {
    final estiloTexto = TextStyle(color: context.titulo, fontSize: 14);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!mostrandoLogin) ...[
          _etiqueta('Nombre completo'),
          TextField(
            controller: nombreController,
            style: estiloTexto,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _decoracion('Tu nombre y apellido', Icons.person_outline),
          ),
          const SizedBox(height: 16),
        ],
        _etiqueta('Correo electrónico'),
        TextField(
          controller: emailController,
          style: estiloTexto,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: _decoracion('ejemplo@correo.com', Icons.mail_outline),
        ),
        const SizedBox(height: 16),
        _etiqueta('Contraseña'),
        TextField(
          controller: passwordController,
          style: estiloTexto,
          obscureText: !passwordVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _continuar(),
          decoration: _decoracion(
            'Tu contraseña',
            Icons.lock_outline,
            suffix: IconButton(
              icon: Icon(
                passwordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 20,
                color: context.secundario,
              ),
              onPressed: () => setState(() => passwordVisible = !passwordVisible),
            ),
          ),
        ),
        if (mostrandoLogin)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _olvidePassword,
              child: Text('¿Olvidaste tu contraseña?',
                  style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w500)),
            ),
          )
        else
          const SizedBox(height: 8),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            onPressed: _cargando ? null : _continuar,
            child: _cargando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(mostrandoLogin ? 'Iniciar sesión' : 'Crear cuenta',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: context.suave, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_user, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Tus datos viajan cifrados y solo tú puedes verlos',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: context.secundario),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPieCambioModo() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(mostrandoLogin ? '¿No tienes cuenta?' : '¿Ya tienes cuenta?',
              style: TextStyle(fontSize: 13, color: context.secundario)),
          TextButton(
            onPressed: () => setState(() => mostrandoLogin = !mostrandoLogin),
            child: Text(
              mostrandoLogin ? 'Regístrate' : 'Inicia sesión',
              style: TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  bool _correoValido(String correo) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correo);

  Future<void> _continuar() async {
    FocusScope.of(context).unfocus();

    final correo = emailController.text.trim();
    final password = passwordController.text;
    final nombre = nombreController.text.trim();

    if (!mostrandoLogin && nombre.isEmpty) {
      _mostrarError('Escribe tu nombre para crear la cuenta');
      return;
    }
    if (!mostrandoLogin && nombre.length > 60) {
      _mostrarError('El nombre es demasiado largo');
      return;
    }
    if (!_correoValido(correo)) {
      _mostrarError('Escribe un correo válido');
      return;
    }
    if (mostrandoLogin && password.isEmpty) {
      _mostrarError('Escribe tu contraseña');
      return;
    }
    if (!mostrandoLogin && password.length < AuthService.minimoContrasena) {
      _mostrarError('La contraseña debe tener al menos ${AuthService.minimoContrasena} caracteres');
      return;
    }

    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _cargando = true);
    try {
      if (mostrandoLogin) {
        await AuthService.entrar(correo: correo, contrasena: password);
        AnalyticsService.inicioSesion();
      } else {
        await AuthService.registrar(nombre: nombre, correo: correo, contrasena: password);
        AnalyticsService.registro();
        mensajero.showSnackBar(
          const SnackBar(content: Text('Cuenta creada. Te enviamos un correo para verificarla.')),
        );
      }
      // Si todo sale bien, la app cambia sola a la pantalla principal.
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mostrarError(AuthService.mensajeError(e));
    }
  }

  void _olvidePassword() {
    final ctrl = TextEditingController(text: emailController.text.trim());
    final mensajero = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Recuperar contraseña'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Te enviaremos un enlace para crear una contraseña nueva.', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            _etiqueta('Correo electrónico'),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: _decoracion('ejemplo@correo.com', Icons.mail_outline),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            onPressed: () async {
              final correo = ctrl.text.trim();
              if (!_correoValido(correo)) {
                mensajero.showSnackBar(const SnackBar(content: Text('Escribe un correo válido')));
                return;
              }
              Navigator.pop(ctx);
              try {
                await AuthService.recuperar(correo);
                mensajero.showSnackBar(const SnackBar(
                  content: Text('Si el correo está registrado, te enviamos un enlace para restablecer tu contraseña.'),
                ));
              } catch (e) {
                mensajero.showSnackBar(SnackBar(content: Text(AuthService.mensajeError(e))));
              }
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }
}









































































