import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class UsuarioProvider extends ChangeNotifier {
  String nombre = 'Usuario';
  String correo = '';

  String? _uid;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  void iniciar(User user) {
    if (_uid == user.uid) return;
    _sub?.cancel();
    _uid = user.uid;
    correo = user.email ?? '';
    final base = (user.displayName ?? '').trim();
    nombre = base.isEmpty ? 'Usuario' : base;
    notifyListeners();

    _sub = AuthService.refUsuario(user.uid).snapshots().listen((doc) {
      final n = (doc.data()?['nombre'] as String?)?.trim();
      if (n != null && n.isNotEmpty && n != nombre) {
        nombre = n;
        notifyListeners();
      }
    }, onError: (_) {});
  }

  void detener() {
    _sub?.cancel();
    _sub = null;
    if (_uid == null && nombre == 'Usuario' && correo.isEmpty) return;
    _uid = null;
    nombre = 'Usuario';
    correo = '';
    notifyListeners();
  }

  Future<void> actualizarNombre(String nuevo) async {
    final uid = _uid;
    var limpio = nuevo.trim();
    if (uid == null || limpio.isEmpty) return;
    if (limpio.length > 60) limpio = limpio.substring(0, 60);
    nombre = limpio;
    notifyListeners();
    AuthService.refUsuario(uid).set({'nombre': limpio}, SetOptions(merge: true)).catchError((_) {});
    try {
      await AuthService.actual?.updateDisplayName(limpio);
    } catch (_) {}
  }
}