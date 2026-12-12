import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class PresupuestosProvider extends ChangeNotifier {
  Map<String, double> _limites = {};
  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  Map<String, double> get limites => Map.unmodifiable(_limites);

  double limitePara(String categoriaId) => _limites[categoriaId] ?? 0;

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = _uid;
    if (uid == null) return null;
    return AuthService.refUsuario(uid).collection('presupuestos');
  }

  /// Empieza a escuchar los topes del usuario en Firestore.
  void iniciar(String uid) {
    if (_uid == uid) return;
    _sub?.cancel();
    _uid = uid;
    _sub = _col!.snapshots().listen((snap) {
      final nuevos = <String, double>{};
      for (final d in snap.docs) {
        final v = d.data()['limite'];
        if (v is num && v > 0) nuevos[d.id] = v.toDouble();
      }
      _limites = nuevos;
      notifyListeners();
    }, onError: (_) {});
  }

  void detener() {
    _sub?.cancel();
    _sub = null;
    if (_uid == null && _limites.isEmpty) return;
    _uid = null;
    _limites = {};
    notifyListeners();
  }

  void establecerLimite(String categoriaId, double limite) {
    if (limite >= 1000000000) limite = 999999999;

    if (limite <= 0) {
      _limites.remove(categoriaId);
    } else {
      _limites[categoriaId] = limite;
    }
    notifyListeners();

    final col = _col;
    if (col == null) return;
    if (limite <= 0) {
      col.doc(categoriaId).delete().catchError((_) {});
    } else {
      col.doc(categoriaId).set({'limite': limite}).catchError((_) {});
    }
  }

  Future<void> eliminarTodo() async {
    final col = _col;
    if (col == null) return;
    await AuthService.vaciarColeccion(col);
  }
}