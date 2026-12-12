import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/meta.dart';
import '../services/auth_service.dart';

class MetasProvider extends ChangeNotifier {
  static const double _tope = 999999999;

  List<Meta> _metas = [];
  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<Meta> get metas => List.unmodifiable(_metas);

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = _uid;
    if (uid == null) return null;
    return AuthService.refUsuario(uid).collection('metas');
  }

  /// Empieza a escuchar las metas del usuario en Firestore.
  void iniciar(String uid) {
    if (_uid == uid) return;
    _sub?.cancel();
    _uid = uid;
    _sub = _col!.snapshots().listen((snap) {
      final lista = snap.docs.map(_desdeDoc).whereType<Meta>().toList();
      lista.sort((a, b) {
        if (a.cumplida != b.cumplida) return a.cumplida ? 1 : -1;
        return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
      _metas = lista;
      notifyListeners();
    }, onError: (_) {});
  }

  void detener() {
    _sub?.cancel();
    _sub = null;
    if (_uid == null && _metas.isEmpty) return;
    _uid = null;
    _metas = [];
    notifyListeners();
  }

  Meta? _desdeDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    try {
      final m = d.data();
      return Meta(
        id: d.id,
        nombre: m['nombre'] as String,
        icono: (m['icono'] as String?) ?? 'ahorro',
        objetivo: (m['objetivo'] as num).toDouble(),
        ahorrado: (m['ahorrado'] as num).toDouble(),
        fechaLimite: (m['fechaLimite'] as Timestamp?)?.toDate(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Ejecuta una escritura y devuelve null si salió bien, o un mensaje de error.
  Future<String?> _ejecutar(Future<void> Function() accion) async {
    try {
      await accion().timeout(const Duration(seconds: 6));
      return null;
    } on TimeoutException {
      // Sin conexión: el cambio queda guardado en el teléfono y se sube después.
      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return 'No tienes permiso para guardar esta meta.';
      if (e.code == 'not-found') return 'Esta meta ya no existe.';
      return 'No se pudo guardar (${e.code}).';
    } catch (_) {
      return 'No se pudo guardar el cambio.';
    }
  }

  /// Crea o edita una meta. Devuelve null si todo salió bien.
  Future<String?> guardar(Meta m, {required bool nueva}) async {
    final col = _col;
    if (col == null) return 'No hay una sesión iniciada.';
    var nombre = m.nombre.trim();
    if (nombre.isEmpty) return 'Escribe un nombre para tu meta.';
    if (nombre.length > 60) nombre = nombre.substring(0, 60);
    if (m.objetivo <= 0 || m.objetivo > _tope) return 'La meta debe ser mayor que 0.';
    if (m.ahorrado < 0 || m.ahorrado > _tope) return 'El ahorro no es válido.';

    final ref = col.doc(m.id);
    final fecha = m.fechaLimite;
    return _ejecutar(() {
      if (nueva) {
        return ref.set({
          'nombre': nombre,
          'icono': m.icono,
          'objetivo': m.objetivo,
          'ahorrado': m.ahorrado,
          if (fecha != null) 'fechaLimite': Timestamp.fromDate(fecha),
          'creadoEn': FieldValue.serverTimestamp(),
        });
      }
      return ref.update({
        'nombre': nombre,
        'icono': m.icono,
        'objetivo': m.objetivo,
        'ahorrado': m.ahorrado,
        'fechaLimite': fecha == null ? FieldValue.delete() : Timestamp.fromDate(fecha),
      });
    });
  }

  /// Suma dinero a lo ahorrado de una meta.
  Future<String?> agregarAhorro(String id, double monto) async {
    final col = _col;
    if (col == null) return 'No hay una sesión iniciada.';
    if (monto <= 0) return 'Escribe un monto mayor que 0.';
    final actual = _metas.where((m) => m.id == id).toList();
    if (actual.isNotEmpty && actual.first.ahorrado + monto > _tope) {
      return 'El monto es demasiado grande.';
    }
    return _ejecutar(() => col.doc(id).update({'ahorrado': FieldValue.increment(monto)}));
  }

  void eliminar(String id) {
    _col?.doc(id).delete().catchError((_) {});
  }

  Future<void> eliminarTodo() async {
    final col = _col;
    if (col == null) return;
    await AuthService.vaciarColeccion(col);
  }
}