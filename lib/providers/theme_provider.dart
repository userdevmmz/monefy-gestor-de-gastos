import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../services/auth_service.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _modo = ThemeMode.light;
  AcentoColor _acento = AppColors.acentos[0];

  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  ThemeMode get modo => _modo;

  bool get esOscuro => _modo == ThemeMode.dark;

  AcentoColor get acento => _acento;

  /// Empieza a leer el color y el modo guardados en la cuenta del usuario.
  void iniciar(String uid) {
    if (_uid == uid) return;
    _sub?.cancel();
    _uid = uid;
    _sub = AuthService.refUsuario(uid).snapshots().listen((doc) {
      final datos = doc.data();
      if (datos == null) return;
      var cambio = false;

      final idAcento = datos['acento'];
      final acento = AppColors.acentos.firstWhere((a) => a.id == idAcento, orElse: () => _acento);
      if (acento.id != _acento.id) {
        _acento = acento;
        AppColors.aplicarAcento(acento);
        cambio = true;
      }

      final modo = _modoDesdeTexto(datos['modo']);
      if (modo != _modo) {
        _modo = modo;
        cambio = true;
      }

      if (cambio) notifyListeners();
    }, onError: (_) {});
  }

  void detener() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
  }

  void cambiarAcento(AcentoColor nuevo) {
    _acento = nuevo;
    AppColors.aplicarAcento(nuevo);
    notifyListeners();
    _guardar({'acento': nuevo.id});
  }

  void cambiarModo(ThemeMode nuevoModo) {
    _modo = nuevoModo;
    notifyListeners();
    _guardar({'modo': _textoDeModo(nuevoModo)});
  }

  void _guardar(Map<String, dynamic> datos) {
    final uid = _uid;
    if (uid == null) return;
    AuthService.refUsuario(uid).set(datos, SetOptions(merge: true)).catchError((_) {});
  }

  static String _textoDeModo(ThemeMode m) {
    switch (m) {
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
      case ThemeMode.light:
        return 'light';
    }
  }

  static ThemeMode _modoDesdeTexto(dynamic t) {
    switch (t) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }
}