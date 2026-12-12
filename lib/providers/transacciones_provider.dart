import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/transaccion.dart';
import '../services/auth_service.dart';

class TransaccionesProvider extends ChangeNotifier {
  List<Transaccion> _transacciones = [];
  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<Transaccion> get transacciones => List.unmodifiable(_transacciones);

  List<Transaccion> get transaccionesOrdenadas {
    final lista = [..._transacciones];
    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = _uid;
    if (uid == null) return null;
    return AuthService.refUsuario(uid).collection('transacciones');
  }

  /// Empieza a escuchar los movimientos del usuario en Firestore.
  void iniciar(String uid) {
    if (_uid == uid) return;
    _sub?.cancel();
    _uid = uid;
    _sub = _col!.snapshots().listen((snap) {
      _transacciones = snap.docs.map(_desdeDoc).whereType<Transaccion>().toList();
      notifyListeners();
    }, onError: (_) {});
  }

  void detener() {
    _sub?.cancel();
    _sub = null;
    if (_uid == null && _transacciones.isEmpty) return;
    _uid = null;
    _transacciones = [];
    notifyListeners();
  }

  Transaccion? _desdeDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    try {
      final m = d.data();
      return Transaccion(
        id: d.id,
        monto: (m['monto'] as num).toDouble(),
        tipo: m['tipo'] == 'ingreso' ? TipoTransaccion.ingreso : TipoTransaccion.gasto,
        categoriaId: m['categoriaId'] as String,
        fecha: (m['fecha'] as Timestamp).toDate(),
        nota: m['nota'] as String?,
        montoOriginal: (m['montoOriginal'] as num?)?.toDouble(),
        monedaOriginal: m['monedaOriginal'] as String?,
        monedaConvertida: m['monedaConvertida'] as String?,
        tasaCambio: (m['tasaCambio'] as num?)?.toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  void agregar(Transaccion t) {
    final col = _col;
    if (col == null) return;
    if (t.monto <= 0 || t.monto >= 1000000000) return;

    var nota = (t.nota ?? '').trim();
    if (nota.length > 200) nota = nota.substring(0, 200);

    col.doc(t.id).set({
      'monto': t.monto,
      'tipo': t.tipo.name,
      'categoriaId': t.categoriaId,
      'fecha': Timestamp.fromDate(t.fecha),
      if (nota.isNotEmpty) 'nota': nota,
      if (t.esConvertido) ...{
        'montoOriginal': t.montoOriginal,
        'monedaOriginal': t.monedaOriginal,
        'montoConvertido': t.monto,
        'monedaConvertida': t.monedaConvertida,
        'tasaCambio': t.tasaCambio,
      },
      'creadoEn': FieldValue.serverTimestamp(),
    }).catchError((_) {});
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