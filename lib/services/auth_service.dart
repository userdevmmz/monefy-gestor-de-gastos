import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Todo lo relacionado con la cuenta del usuario (Firebase Authentication)
/// y con su documento de perfil en Firestore: users/{uid}.
class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const int minimoContrasena = 8;

  static User? get actual => _auth.currentUser;
  static Stream<User?> get cambios => _auth.authStateChanges();

  static DocumentReference<Map<String, dynamic>> refUsuario(String uid) =>
      _db.collection('users').doc(uid);

  // ---------- Registro / acceso ----------

  static Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: correo, password: contrasena);
    final user = cred.user!;
    try {
      await user.updateDisplayName(nombre);
    } catch (_) {}
    try {
      await refUsuario(user.uid)
          .set({
            'nombre': nombre,
            'correo': correo,
            'moneda': 'MXN',
            'acento': 'morado',
            'modo': 'light',
            'creadoEn': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
    try {
      await user.sendEmailVerification();
    } catch (_) {}
  }

  static Future<void> entrar({required String correo, required String contrasena}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: correo, password: contrasena);
    await _asegurarPerfil(cred.user!);
  }

  /// Si por alguna razón la cuenta no tiene documento de perfil, lo crea.
  static Future<void> _asegurarPerfil(User user) async {
    try {
      final ref = refUsuario(user.uid);
      final doc = await ref.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 8));
      if (doc.exists) return;
      final correo = user.email ?? '';
      var nombre = (user.displayName ?? '').trim();
      if (nombre.isEmpty) nombre = correo.contains('@') ? correo.split('@').first : 'Usuario';
      if (nombre.length > 60) nombre = nombre.substring(0, 60);
      await ref
          .set({
            'nombre': nombre,
            'correo': correo,
            'moneda': 'MXN',
            'acento': 'morado',
            'modo': 'light',
            'creadoEn': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  static Future<void> salir() => _auth.signOut();

  static Future<void> recuperar(String correo) => _auth.sendPasswordResetEmail(email: correo);

  
  static bool get correoVerificado => _auth.currentUser?.emailVerified ?? true;

  static Future<void> reenviarVerificacion() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Vuelve a consultar a Firebase si el correo ya fue verificado.
  static Future<bool> refrescarVerificacion() async {
    final user = _auth.currentUser;
    if (user == null) return true;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? true;
  }

  // ---------- Operaciones sensibles (piden la contraseña otra vez) ----------

  static Future<void> _reautenticar(String contrasena) async {
    final user = _auth.currentUser;
    final correo = user?.email;
    if (user == null || correo == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    final credencial = EmailAuthProvider.credential(email: correo, password: contrasena);
    await user.reauthenticateWithCredential(credencial);
  }

  static Future<void> cambiarContrasena({required String actual, required String nueva}) async {
    await _reautenticar(actual);
    await _auth.currentUser!.updatePassword(nueva);
  }

  /// Borra los datos del usuario, su perfil y su cuenta.
  static Future<void> eliminarCuenta(String contrasena) async {
    await _reautenticar(contrasena);
    final user = _auth.currentUser!;
    final ref = refUsuario(user.uid);
    await vaciarColeccion(ref.collection('transacciones'));
    await vaciarColeccion(ref.collection('presupuestos'));
    await vaciarColeccion(ref.collection('metas'));
    await ref.delete();
    await user.delete();
  }

  /// Borra todos los documentos de una colección, por lotes.
  static Future<void> vaciarColeccion(CollectionReference<Map<String, dynamic>> col) async {
    while (true) {
      final snap = await col.limit(400).get();
      if (snap.docs.isEmpty) break;
      final lote = _db.batch();
      for (final d in snap.docs) {
        lote.delete(d.reference);
      }
      await lote.commit();
    }
  }

  // ---------- Mensajes de error en español ----------

  static String mensajeError(Object e, {bool reautenticando = false}) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'El correo no es válido.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return reautenticando ? 'La contraseña actual es incorrecta.' : 'Correo o contraseña incorrectos.';
        case 'email-already-in-use':
          return 'Ya existe una cuenta con ese correo.';
        case 'weak-password':
          return 'La contraseña es muy débil.';
        case 'network-request-failed':
          return 'Sin conexión. Revisa tu internet.';
        case 'too-many-requests':
          return 'Demasiados intentos. Espera unos minutos e inténtalo de nuevo.';
        case 'user-disabled':
          return 'Esta cuenta está deshabilitada.';
        case 'requires-recent-login':
          return 'Por seguridad, cierra sesión, vuelve a entrar e inténtalo otra vez.';
        case 'operation-not-allowed':
          return 'El acceso con correo y contraseña no está activado en Firebase.';
        default:
          return 'No se pudo completar la acción (${e.code}).';
      }
    }
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') return 'No tienes permiso para hacer esto.';
      if (e.code == 'unavailable') return 'Sin conexión. Revisa tu internet.';
      return 'Error del servidor (${e.code}).';
    }
    return 'Ocurrió un error inesperado.';
  }
}