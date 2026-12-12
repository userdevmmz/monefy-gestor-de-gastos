<div align="center">

# 💰 Monefy — Gestor de Gastos

**Controla tus ingresos y gastos de forma sencilla desde tu teléfono Android.**

[![Descargar APK](https://img.shields.io/badge/Descargar-APK-2ea44f?style=for-the-badge&logo=android&logoColor=white)](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest)
![Versión](https://img.shields.io/github/v/release/userdevmmz/monefy-gestor-de-gastos?style=for-the-badge&label=versi%C3%B3n)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white)

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)

</div>

---

## 📥 Descargar e instalar

1. Ve a **[Releases](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest)** y descarga `monefy-v1.0.0.apk`.
2. Ábrelo en tu teléfono Android.
3. Si te lo pide, permite **"Instalar apps de fuentes desconocidas"**.

> **Requisitos:** Android 7.0 o superior.

---

App móvil para llevar el control de ingresos y gastos personales, hecha en Flutter con Firebase.
Materia: Desarrollo de aplicaciones móviles – UT Tabasco.

## Funciones
- Registro de ingresos y gastos con categorías y notas.
- Historial por mes con búsqueda y filtros (todos / gastos / ingresos).
- Estadísticas y análisis: distribución por categoría, promedio diario y cierre estimado.
- Presupuestos por categoría y metas de ahorro.
- Gastos en otras monedas (USD, EUR...) convertidos a la moneda principal con una API de tipo de cambio.
- Reporte en PDF.
- Modo claro/oscuro y color de acento configurable.
- Deshacer al borrar un movimiento y al escribir un monto.

## Arquitectura
Proyecto organizado por capas dentro de `lib/`:
- `models/`: clases de datos (Transaccion, Categoria, Meta...).
- `providers/`: estado de la app y acceso a Firestore.
- `screens/`: pantallas (Inicio, Historial, Estadísticas, Perfil, Registrar...).
- `services/`: servicios externos (conversión de monedas, Analytics, autenticación).
- `widgets/` y `core/`: componentes reutilizables, tema y navegación.

## Manejo de estado
Provider (`ChangeNotifier`): `TransaccionesProvider`, `PresupuestosProvider`, `MetasProvider`, `MonedaProvider`, `UsuarioProvider`, `ThemeProvider`, `ConversionProvider`.

## Persistencia
- Firebase Authentication (correo y contraseña).
- Cloud Firestore: datos por usuario en `users/{uid}/transacciones`, presupuestos y metas, con actualización en tiempo real.
- Reglas de seguridad: cada usuario solo puede leer y escribir sus propios datos.
- Firebase Analytics: eventos de inicio de sesión y uso.

## Navegación y UI
Material 3, barra de navegación inferior animada con botón central "+", transiciones entre pantallas y flecha de regreso.

## Cómo ejecutarla
Primero `flutter pub get` y después `flutter run`.

## Cómo generar el APK
Con el comando `flutter build apk --release`.
El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.

## Tecnologías
Flutter, Dart, Provider, Firebase (Auth, Firestore, Analytics), API de tipo de cambio, pdf/printing.
