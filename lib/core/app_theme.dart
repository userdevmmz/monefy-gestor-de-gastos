import 'package:flutter/material.dart';

const String nombreApp = 'Monefy';

/// Un color de acento elegible desde Perfil.
class AcentoColor {
  final String id;
  final String corto;
  final String nombre;
  final Color primary;
  final Color light;
  final Color container;
  final Color soft;
  final Color tint;
  const AcentoColor({
    required this.id,
    required this.corto,
    required this.nombre,
    required this.primary,
    required this.light,
    required this.container,
    required this.soft,
    required this.tint,
  });
}

class AppColors {
  static const acentos = <AcentoColor>[
    AcentoColor(
      id: 'morado',
      corto: 'Morado',
      nombre: 'Morado Suave',
      primary: Color(0xFF624DA5),
      light: Color(0xFF9B8AD6),
      container: Color(0xFF7B66C0),
      soft: Color(0xFFE8DEFF),
      tint: Color(0xFFF0EFFB),
    ),
    AcentoColor(
      id: 'azul',
      corto: 'Azul',
      nombre: 'Azul Cielo',
      primary: Color(0xFF2F6FD0),
      light: Color(0xFF8FB4EC),
      container: Color(0xFF4C88E0),
      soft: Color(0xFFD9E7FB),
      tint: Color(0xFFEEF4FD),
    ),
    AcentoColor(
      id: 'verde',
      corto: 'Verde',
      nombre: 'Verde Menta',
      primary: Color(0xFF1E8E66),
      light: Color(0xFF84D1B2),
      container: Color(0xFF34A87C),
      soft: Color(0xFFD5F2E6),
      tint: Color(0xFFECF8F2),
    ),
    AcentoColor(
      id: 'rosa',
      corto: 'Rosa',
      nombre: 'Rosa Coral',
      primary: Color(0xFFD6446B),
      light: Color(0xFFF0A0B4),
      container: Color(0xFFE36485),
      soft: Color(0xFFFADCE4),
      tint: Color(0xFFFDEEF2),
    ),
  ];

  static AcentoColor _acento = acentos[0];
  static AcentoColor get acento => _acento;
  static void aplicarAcento(AcentoColor a) => _acento = a;

  static Color get primary => _acento.primary;
  static Color get primaryLight => _acento.light;
  static Color get primaryContainer => _acento.container;
  static Color get primarySoft => _acento.soft;
  static Color get primaryTint => _acento.tint;

  static const background = Color(0xFFFAF9FE);
  static const textTitle = Color(0xFF1A1C1F);
  static const textSecondary = Color(0xFF484551);

  static const backgroundDark = Color(0xFF1A1C1F);
  static const surfaceDark = Color(0xFF2A2A2E);
  static const textTitleDark = Color(0xFFF1F0F5);
  static const textSecondaryDark = Color(0xFFB0AEB8);

  static const ingresoColor = Color(0xFF1B5E20);
  static const ingresoSoft = Color(0xFFE8F7F0);
  static const ingresoAccent = Color(0xFF2E7D32);

  static const gastoColor = Color(0xFFBA1A1A);
  static const gastoSoft = Color(0xFFFFEDEF);
  static const gastoAccent = Color(0xFFFF7A8A);
}

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        surface: AppColors.background,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: AppColors.textTitle, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: AppColors.textTitle),
        bodySmall: TextStyle(color: AppColors.textSecondary),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textTitle,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF4F3F8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.backgroundDark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryLight,
        brightness: Brightness.dark,
        surface: AppColors.surfaceDark,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: AppColors.textTitleDark, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: AppColors.textTitleDark),
        bodySmall: TextStyle(color: AppColors.textSecondaryDark),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundDark,
        foregroundColor: AppColors.textTitleDark,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// Colores que cambian solos entre claro y oscuro.
/// Uso dentro de cualquier pantalla:  context.superficie, context.suave...
extension ColoresTema on BuildContext {
  bool get oscuro => Theme.of(this).brightness == Brightness.dark;
  Color get superficie => oscuro ? AppColors.surfaceDark : Colors.white;
  Color get suave => oscuro ? const Color(0xFF34343A) : const Color(0xFFF4F3F8);
  Color get titulo => oscuro ? AppColors.textTitleDark : AppColors.textTitle;
  Color get secundario => oscuro ? AppColors.textSecondaryDark : AppColors.textSecondary;
}