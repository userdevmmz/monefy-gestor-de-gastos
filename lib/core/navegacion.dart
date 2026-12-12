import 'package:flutter/material.dart';

/// Pestaña seleccionada de la barra de abajo (0 = Inicio).
final ValueNotifier<int> tabSeleccionada = ValueNotifier<int>(0);

/// Flecha de retroceso para las pantallas de la barra de abajo.
/// Usa el color del AppBar (claro/oscuro) y mide 48x48.
class BotonAtras extends StatelessWidget {
  const BotonAtras({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: 'Atrás',
      onPressed: () => tabSeleccionada.value = 0,
    );
  }
}