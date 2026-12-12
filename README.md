<p align="center">
  <img src="docs/logo.png" alt="Monefy" width="96">
</p>

<h1 align="center">Monefy</h1>

<p align="center">
  Aplicación Android para el control de ingresos y gastos personales.
</p>

<p align="center">
  <a href="https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest"><img src="https://img.shields.io/github/v/release/userdevmmz/monefy-gestor-de-gastos?label=release&color=8B5CF6" alt="Release"></a>
  <img src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black" alt="Firebase">
</p>

---

Proyecto desarrollado para la materia **Desarrollo de Aplicaciones Móviles** en la Universidad Tecnológica de Tabasco.

## Funcionalidades

- Registro de ingresos y gastos con categoría y nota.
- Historial mensual con búsqueda y filtros por tipo de movimiento.
- Estadísticas: distribución por categoría, promedio diario y cierre estimado del mes.
- Presupuestos por categoría y metas de ahorro.
- Registro de gastos en otras monedas con conversión automática a la moneda principal.
- Exportación de reportes en PDF.
- Tema claro/oscuro y color de acento configurable.
- Opción de deshacer al eliminar un movimiento.

## Descarga

**[Descargar monefy-v1.0.0.apk](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest/download/monefy-v1.0.0.apk)** — abre este enlace desde tu teléfono Android para descargar e instalar la app. También está disponible en [Releases](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest).

Requiere Android 7.0 o superior. Al instalar, Android puede pedir permiso para instalar apps de fuentes desconocidas.

## Tecnologías

- **Flutter / Dart** con Material 3
- **Provider** para el manejo de estado
- **Firebase Authentication** (correo y contraseña)
- **Cloud Firestore** con sincronización en tiempo real
- **Firebase Analytics**
- **pdf / printing** para la generación de reportes
- API pública de tipo de cambio

## Arquitectura

El código está organizado por capas dentro de `lib/`:

```
lib/
├── core/        Tema, navegación, monedas y cálculos financieros
├── models/      Modelos de datos (Transaccion, Categoria, Meta)
├── providers/   Estado de la aplicación y acceso a Firestore
├── screens/     Pantallas
├── services/    Autenticación, analítica y conversión de monedas
└── widgets/     Componentes reutilizables
```

Los providers (`TransaccionesProvider`, `PresupuestosProvider`, `MetasProvider`, `MonedaProvider`, `UsuarioProvider`, `ThemeProvider`, `ConversionProvider`) extienden `ChangeNotifier` y concentran la lógica de negocio y la comunicación con Firestore.

## Datos y seguridad

Cada usuario tiene sus datos en `users/{uid}`, con las subcolecciones `transacciones`, `presupuestos` y `metas`. Las reglas de Firestore restringen la lectura y escritura al propietario de los datos y validan la estructura de cada documento.

## Ejecución local

Los archivos de configuración de Firebase no se incluyen en el repositorio. Para ejecutar el proyecto, conecta tu propio proyecto de Firebase con [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup):

```bash
flutterfire configure
flutter pub get
flutter run
```

Para generar el APK de producción:

```bash
flutter build apk --release
```

El archivo se genera en `build/app/outputs/flutter-apk/app-release.apk`.
