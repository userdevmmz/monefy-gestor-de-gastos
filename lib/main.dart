import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'providers/presupuestos_provider.dart';
import 'providers/metas_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transacciones_provider.dart';
import 'providers/usuario_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'providers/moneda_provider.dart';
import 'providers/conversion_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UsuarioProvider()),
        ChangeNotifierProvider(create: (_) => TransaccionesProvider()),
        ChangeNotifierProvider(create: (_) => PresupuestosProvider()),
        ChangeNotifierProvider(create: (_) => MetasProvider()),
        ChangeNotifierProvider(create: (_) => MonedaProvider()),
        ChangeNotifierProvider(create: (_) => ConversionProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, tema, _) {
          return MaterialApp(
            title: 'Monefy',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: tema.modo,
                        builder: (context, child) => KeyedSubtree(
              key: ValueKey(context.watch<MonedaProvider>().actual.codigo),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const PuertaAuth(),
          );
        },
      ),
    );
  }
}


class PuertaAuth extends StatefulWidget {
  const PuertaAuth({super.key});

  @override
  State<PuertaAuth> createState() => _PuertaAuthState();
}

class _PuertaAuthState extends State<PuertaAuth> with WidgetsBindingObserver {
  static const Duration _maxInactividad = Duration(minutes: 30);
  DateTime? _pausadoEn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausadoEn = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final desde = _pausadoEn;
      _pausadoEn = null;
      if (desde != null &&
          AuthService.actual != null &&
          DateTime.now().difference(desde) > _maxInactividad) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        AuthService.salir();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.cambios,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snap.data;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final tema = context.read<ThemeProvider>();
          final usuario = context.read<UsuarioProvider>();
          final trans = context.read<TransaccionesProvider>();
          final pres = context.read<PresupuestosProvider>();
          final metas = context.read<MetasProvider>();
          final moneda = context.read<MonedaProvider>();
          if (user == null) {
            tema.detener();
            usuario.detener();
            trans.detener();
            pres.detener();
            metas.detener();
          } else {
            tema.iniciar(user.uid);
            usuario.iniciar(user);
            trans.iniciar(user.uid);
            pres.iniciar(user.uid);
            metas.iniciar(user.uid);
            moneda.iniciar(user.uid);
          }
        });

        return user == null ? const LoginScreen() : const MainShell();
      },
    );
  }
}