import 'package:flutter/material.dart';

class Meta {
  final String id;
  final String nombre;
  final String icono;
  final double objetivo;
  final double ahorrado;
  final DateTime? fechaLimite;

  const Meta({
    required this.id,
    required this.nombre,
    required this.icono,
    required this.objetivo,
    required this.ahorrado,
    this.fechaLimite,
  });

  double get progreso => objetivo <= 0 ? 0 : (ahorrado / objetivo).clamp(0.0, 1.0);

  bool get cumplida => objetivo > 0 && ahorrado >= objetivo;

  double get faltante => objetivo > ahorrado ? objetivo - ahorrado : 0;
}

const Map<String, IconData> iconosMeta = {
  'ahorro': Icons.savings_outlined,
  'viaje': Icons.flight_takeoff,
  'casa': Icons.home_outlined,
  'auto': Icons.directions_car_outlined,
  'celular': Icons.smartphone,
  'estudio': Icons.school_outlined,
  'emergencia': Icons.health_and_safety_outlined,
  'regalo': Icons.card_giftcard,
};

IconData iconoDeMeta(String clave) => iconosMeta[clave] ?? Icons.savings_outlined;