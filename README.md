<div align="center">

<img src="docs/logo.png" alt="Logo de Monefy" width="120">

# Monefy — Gestor de Gastos

**App móvil para llevar el control de ingresos y gastos personales.**

[![Descargar APK](https://img.shields.io/badge/Descargar-APK-8B5CF6?style=for-the-badge&logo=android&logoColor=white)](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest)
![Versión](https://img.shields.io/github/v/release/userdevmmz/monefy-gestor-de-gastos?style=for-the-badge&label=versi%C3%B3n&color=A78BFA)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white)

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Material 3](https://img.shields.io/badge/Material%203-757575?style=flat-square&logo=materialdesign&logoColor=white)

</div>

---

## 🎓 Datos del proyecto

| | |
|---|---|
| **Materia** | Desarrollo de aplicaciones móviles |
| **Institución** | Universidad Tecnológica de Tabasco (UT Tabasco) |
| **Tipo** | Proyecto escolar — aplicación Android |
| **Versión** | 1.0.0 |

---

## ✨ Funciones

| | Función | Descripción |
|:-:|---|---|
| 💸 | **Ingresos y gastos** | Registro de movimientos con categorías y notas. |
| 🗂️ | **Historial** | Movimientos por mes, con búsqueda y filtros (todos / gastos / ingresos). |
| 📊 | **Estadísticas** | Distribución por categoría, promedio diario y cierre estimado del mes. |
| 🎯 | **Presupuestos y metas** | Límite de gasto por categoría y metas de ahorro. |
| 💱 | **Otras monedas** | Gastos en USD, EUR… convertidos a la moneda principal con tipo de cambio en línea. |
| 📄 | **Reporte en PDF** | Genera un reporte de tus movimientos. |
| 🎨 | **Personalización** | Modo claro/oscuro y color de acento configurable. |
| ↩️ | **Deshacer** | Recupera un movimiento borrado o un monto mal escrito. |

---

## 📥 Descargar e instalar

1. Ve a **[Releases](https://github.com/userdevmmz/monefy-gestor-de-gastos/releases/latest)** y descarga `monefy-v1.0.0.apk`.
2. Ábrelo en tu teléfono Android.
3. Si te lo pide, permite **"Instalar apps de fuentes desconocidas"**.

> **Requisitos:** Android 7.0 o superior y conexión a internet.

---

## 🏗️ Arquitectura

La app está organizada por capas. Las pantallas leen el estado desde los *providers*, y estos se comunican con Firebase y con los servicios externos.

```mermaid
flowchart TD
    UI["📱 screens/ y widgets/<br/>Interfaz de usuario"] --> P["🔄 providers/<br/>Estado de la app (ChangeNotifier)"]
    P --> M["📦 models/<br/>Transaccion · Categoria · Meta"]
    P --> FS[("☁️ Cloud Firestore<br/>datos por usuario")]
    P --> S["🛠️ services/"]
    S --> AUTH["🔐 Firebase Auth"]
    S --> AN["📈 Firebase Analytics"]
    S --> API["💱 API de tipo de cambio"]
```

### Manejo de estado

Se usa **Provider** con `ChangeNotifier`:

`TransaccionesProvider` · `PresupuestosProvider` · `MetasProvider` · `MonedaProvider` · `UsuarioProvider` · `ThemeProvider` · `ConversionProvider`

### Estructura de carpetas

```
lib/
├── core/        → tema, navegación, monedas y cálculos financieros
├── models/      → clases de datos (Transaccion, Categoria, Meta)
├── providers/   → estado de la app y acceso a Firestore
├── screens/     → pantallas (Inicio, Historial, Estadísticas, Metas, Perfil…)
├── services/    → autenticación, Analytics y conversión de monedas
├── widgets/     → componentes reutilizables (gráfica de dona, convertidor…)
└── main.dart    → punto de entrada
```

---

## ☁️ Persistencia y seguridad

- **Firebase Authentication** — inicio de sesión con correo y contraseña.
- **Cloud Firestore** — los datos de cada usuario se guardan en `users/{uid}/…` (transacciones, presupuestos y metas) y se actualizan en tiempo real.
- **Reglas de seguridad** — cada usuario solo puede leer y escribir **sus propios datos**, y se valida el formato de cada registro (montos positivos, campos permitidos, longitud de textos).
- **Firebase Analytics** — eventos de inicio de sesión y uso.

---

## 🧭 Navegación e interfaz

Diseño con **Material 3**, barra de navegación inferior animada con botón central **"+"** para registrar movimientos, transiciones entre pantallas y flecha de regreso.

---

## 💻 Ejecutar el proyecto

```bash
flutter pub get      # instala las dependencias
flutter run          # ejecuta la app en un emulador o teléfono
```

### Generar el APK

```bash
flutter build apk --release
```

El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.

---

## 🧰 Tecnologías

| Área | Herramienta |
|---|---|
| Framework | Flutter (Dart) |
| Estado | Provider |
| Backend | Firebase Auth · Cloud Firestore · Firebase Analytics |
| Reportes | pdf · printing |
| Datos externos | API de tipo de cambio |

---

<div align="center">

Hecho por **[userdevmmz](https://github.com/userdevmmz)** · UT Tabasco 🇲🇽

</div>
