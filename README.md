# Control de Asistencia — Streams, Observables, Módulos y Almacenamiento Local

Aplicación Flutter para gestionar estudiantes y asistencias, con arquitectura modular, estado reactivo mediante GetX, eventos con Streams y persistencia local.

## Características

- Inicio de sesión local con roles de demostración.
- Gestión y búsqueda de estudiantes.
- Registro individual y grupal de asistencia.
- Historial, auditoría y exportación CSV.
- Ocho módulos funcionales: acceso, panel, estudiantes, asistencia, historial, perfil, configuración e información de la aplicación.
- Observables de GetX y eventos en tiempo real mediante Streams.
- Persistencia local mediante SQLite en plataformas compatibles y Hive/IndexedDB en Web.
- Caché con expiración configurable y recuperación de datos.
- Preferencias persistentes y perfil editable.

## Requisitos

- Flutter SDK estable.
- Dart incluido con Flutter.
- Android Studio o navegador Chrome para ejecutar la aplicación.

## Instalación

```bash
flutter pub get
```

## Ejecución Web

Ejecuta siempre con el puerto fijo `8080` para conservar el mismo origen del navegador y acceder al mismo almacenamiento IndexedDB:

```bash
flutter run -d chrome --web-port=8080
```

Abre `http://localhost:8080`.

## Ejecución Android

```bash
flutter devices
flutter run
```

Para generar un APK de depuración:

```bash
flutter build apk --debug
```

El archivo se genera en `build/app/outputs/flutter-apk/app-debug.apk`.

## Usuarios de demostración

| Rol | Correo | Contraseña |
|---|---|---|
| Docente | `profesor@colegio.com` | `123456` |
| Coordinador | `coordinador@colegio.com` | `admin123` |

## Validaciones realizadas

- `dart format --output=none --set-exit-if-changed lib test`
- `flutter analyze` — sin problemas reportados.
- `flutter test` — 7 pruebas aprobadas.
- `flutter build web` — compilación correcta.
- `flutter build apk --debug` — compilación correcta.

La compilación nativa de Windows requiere Visual Studio con la carga de trabajo **Desktop development with C++**.

## Nota sobre persistencia Web

Hive utiliza IndexedDB en el navegador. Por ello, utiliza siempre el mismo origen (protocolo, host y puerto). Para desarrollo, conserva `http://localhost:8080`; abrir la aplicación con otro puerto crea un almacenamiento independiente.

## Tecnologías

Flutter, Dart, GetX, Hive, SQLite, IndexedDB, Streams, Rx y `package_info_plus`.
