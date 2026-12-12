import 'package:flutter/material.dart';

class Categoria {
  final String id;
  final String nombre;
  final String subtitulo;
  final IconData icono;
  final Color colorFondo;
  final Color colorIcono;

  /// Color vivo para dona y barras (más legible que el color del ícono).
  Color get colorGrafica => _coloresGrafica[id] ?? colorIcono;

  const Categoria({
    required this.id,
    required this.nombre,
    this.subtitulo = '',
    required this.icono,
    required this.colorFondo,
    required this.colorIcono,
  });
}

const Map<String, Color> _coloresGrafica = {
  'comida': Color(0xFFF0A257),
  'casa': Color(0xFF6B82DE),
  'compras': Color(0xFF9A7FDB),
  'ocio': Color(0xFFE5737A),
  'transporte': Color(0xFF49B196),
  'salud': Color(0xFFE0709B),
  'escuela': Color(0xFF4DB5E6),
  'otros_gasto': Color(0xFFA6A5B0),
};

final List<Categoria> categoriasGasto = [
  Categoria(id: 'comida', nombre: 'Comida', subtitulo: 'Restaurantes', icono: Icons.restaurant, colorFondo: const Color(0xFFF0ECFC), colorIcono: const Color(0xFF624DA5)),
  Categoria(id: 'transporte', nombre: 'Transporte', subtitulo: 'Movilidad', icono: Icons.directions_car, colorFondo: const Color(0xFFE6F3FA), colorIcono: const Color(0xFF3D7A9E)),
  Categoria(id: 'escuela', nombre: 'Escuela', subtitulo: 'Estudios', icono: Icons.school, colorFondo: const Color(0xFFFFEBDD), colorIcono: const Color(0xFFA66133)),
  Categoria(id: 'casa', nombre: 'Casa', subtitulo: 'Servicios', icono: Icons.home, colorFondo: const Color(0xFFE2F6EE), colorIcono: const Color(0xFF2A7E5E)),
  Categoria(id: 'salud', nombre: 'Salud', subtitulo: 'Bienestar', icono: Icons.favorite, colorFondo: const Color(0xFFFDEAEF), colorIcono: const Color(0xFF9A3857)),
  Categoria(id: 'ocio', nombre: 'Ocio', subtitulo: 'Diversión', icono: Icons.sports_esports, colorFondo: const Color(0xFFE9DDFF), colorIcono: const Color(0xFF4D3D77)),
  Categoria(id: 'compras', nombre: 'Compras', subtitulo: 'Tienda', icono: Icons.shopping_bag, colorFondo: const Color(0xFFFFF6E5), colorIcono: const Color(0xFF8C6415)),
  Categoria(id: 'otros_gasto', nombre: 'Otros', subtitulo: 'Varios', icono: Icons.more_horiz, colorFondo: const Color(0xFFECECEC), colorIcono: const Color(0xFF5F5E5A)),
];

final List<Categoria> categoriasIngreso = [
  Categoria(id: 'nomina', nombre: 'Sueldo', subtitulo: 'Sueldo fijo', icono: Icons.work, colorFondo: const Color(0xFFE8DEFF), colorIcono: const Color(0xFF624DA5)),
  Categoria(id: 'freelance', nombre: 'Freelance', subtitulo: 'Proyectos', icono: Icons.auto_awesome, colorFondo: const Color(0xFFE6F3FA), colorIcono: const Color(0xFF226788)),
  Categoria(id: 'rendimiento', nombre: 'Inversión', subtitulo: 'Inversiones', icono: Icons.trending_up, colorFondo: const Color(0xFFE2F6EE), colorIcono: const Color(0xFF1D7A58)),
  Categoria(id: 'venta', nombre: 'Negocio', subtitulo: 'Comercio', icono: Icons.storefront, colorFondo: const Color(0xFFFFEBDD), colorIcono: const Color(0xFFA85822)),
  Categoria(id: 'regalo', nombre: 'Regalos', subtitulo: 'Familiar', icono: Icons.card_giftcard, colorFondo: const Color(0xFFFDEAEF), colorIcono: const Color(0xFF9A3857)),
  Categoria(id: 'otros_ingreso', nombre: 'Otros', subtitulo: 'Varios', icono: Icons.more_horiz, colorFondo: const Color(0xFFFFF6E5), colorIcono: const Color(0xFF8C6415)),
];

Categoria categoriaPorId(String id) {
  return [...categoriasGasto, ...categoriasIngreso]
      .firstWhere((c) => c.id == id, orElse: () => categoriasGasto.last);
}