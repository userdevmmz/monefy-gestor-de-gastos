import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/monedas.dart';
import '../services/auth_service.dart';

class MonedaProvider extends ChangeNotifier {
  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  Moneda get actual => Moneda.actual;

  /// Escucha la moneda guardada en users/{uid}.
  void iniciar(String uid) {
    if (_uid == uid) return;
    _sub?.cancel();
    _uid = uid;
    _sub = AuthService.refUsuario(uid).snapshots().listen((doc) {
      final nueva = Moneda.porCodigo(doc.data()?['moneda'] as String?);
      if (nueva.codigo != Moneda.actual.codigo) {
        Moneda.actual = nueva;
        notifyListeners();
      }
    }, onError: (_) {});
  }

  /// Al cerrar sesión vuelve a la moneda por defecto.
  void detener() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    if (Moneda.actual.codigo != Moneda.porDefecto.codigo) {
      Moneda.actual = Moneda.porDefecto;
      notifyListeners();
    }
  }

  /// Cambia la moneda: se ve al instante y se guarda en Firestore.
  /// Devuelve null si salió bien, o un mensaje de error.
  Future<String?> cambiar(Moneda nueva) async {
    final uid = _uid;
    if (uid == null) return 'No hay una sesión iniciada.';
    final previa = Moneda.actual;
    if (previa.codigo == nueva.codigo) return null;

    Moneda.actual = nueva;
    notifyListeners();
    try {
      await AuthService.refUsuario(uid)
          .set({'moneda': nueva.codigo}, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
      return null;
    } on TimeoutException {
      return null; // sin conexión: se guarda en el teléfono y se sube después
    } on FirebaseException catch (e) {
      Moneda.actual = previa;
      notifyListeners();
      return e.code == 'permission-denied'
          ? 'No tienes permiso para guardar la moneda.'
          : 'No se pudo guardar (${e.code}).';
    } catch (_) {
      Moneda.actual = previa;
      notifyListeners();
      return 'No se pudo guardar la moneda.';
    }
  }
}