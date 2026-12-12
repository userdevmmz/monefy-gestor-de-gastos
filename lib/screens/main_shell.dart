import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';
import '../core/navegacion.dart';
import '../core/page_transitions.dart';
import '../models/transaccion.dart';
import 'estadisticas_screen.dart';
import 'historial_screen.dart';
import 'home_screen.dart';
import 'perfil_screen.dart';
import 'registrar_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int currentIndex = 0;

  final pages = const [
    HomeScreen(),
    HistorialScreen(),
    EstadisticasScreen(),
    PerfilScreen(),
  ];

  @override
  void initState() {
    super.initState();
    tabSeleccionada.value = 0;
    tabSeleccionada.addListener(_alCambiarTab);
  }

  @override
  void dispose() {
    tabSeleccionada.removeListener(_alCambiarTab);
    super.dispose();
  }

  void _alCambiarTab() {
    if (tabSeleccionada.value != currentIndex && mounted) {
      setState(() => currentIndex = tabSeleccionada.value);
    }
  }

  void _abrirRegistrar([TipoTransaccion tipoInicial = TipoTransaccion.gasto]) {
    Navigator.push(context, rutaConTransicion(RegistrarScreen(tipoInicial: tipoInicial)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) tabSeleccionada.value = 0;
      },
      child: Scaffold(
        body: Stack(
          children: [
            for (int i = 0; i < pages.length; i++)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: i != currentIndex,
                  child: AnimatedOpacity(
                    opacity: i == currentIndex ? 1 : 0,
                    duration: Duration(milliseconds: i == currentIndex ? 280 : 90),
                    curve: Curves.easeOut,
                    child: AnimatedSlide(
                      offset: i == currentIndex ? Offset.zero : const Offset(0, 0.03),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      child: pages[i],
                    ),
                  ),
                ),
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            _abrirRegistrar();
          },
          backgroundColor: AppColors.primary,
          child: const Icon(Icons.add, color: Colors.white),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.0)),
          child: BottomAppBar(
            shape: const CircularNotchedRectangle(),
            notchMargin: 8,
            color: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
            height: 60,
            padding: EdgeInsets.zero,
            child: LayoutBuilder(builder: (context, c) {
              final w = (c.maxWidth - 52) / 4;
              final x = currentIndex < 2
                  ? 6 + currentIndex * w
                  : 6 + 2 * w + 40 + (currentIndex - 2) * w;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutBack,
                    left: x + 3,
                    top: 12,
                    width: w - 6,
                    height: 36,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        _navItem(Icons.home_outlined, Icons.home, 'Inicio', 0),
                        _navItem(Icons.receipt_long_outlined, Icons.receipt_long, 'Historial', 1),
                        const SizedBox(width: 40),
                        _navItem(Icons.pie_chart_outline, Icons.pie_chart, 'Análisis', 2),
                        _navItem(Icons.person_outline, Icons.person, 'Perfil', 3),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, IconData iconActivo, String label, int index) {
    final activo = currentIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (!activo) HapticFeedback.mediumImpact();
          tabSeleccionada.value = index;
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey(activo),
                    tween: Tween(begin: activo ? 0.0 : 1.0, end: 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    builder: (context, v, child) =>
                        Transform.scale(scale: 0.6 + 0.4 * v, child: child),
                    child: Icon(
                      activo ? iconActivo : icon,
                      size: 22,
                      color: activo ? Colors.white : context.secundario,
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    child: activo
                        ? Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}