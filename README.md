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

---

## Documentación técnica

### Arquitectura modular

La aplicación evolucionó desde `Binding, Middleware y Routes` hacia una arquitectura por **8 módulos funcionales** apoyados en capas compartidas (`core/`, `models/`, `data/providers/`, `repositories/`, `services/`, `middleware/`, `routes/`):

```text
lib/
├── main.dart
├── core/               # AppBootstrap, AppTheme (claro/oscuro), PasswordHasher (PBKDF2), DateUtilsHelper, StorageConstants
├── models/             # Student, AttendanceRecord, AttendanceAuditEntry, AttendanceSummary, TeacherSession, UserProfile
├── data/providers/     # HiveStorageProvider, AcademicDatabaseProvider, SqliteAcademicDatabaseProvider, WebAcademicDatabaseProvider
├── repositories/       # StudentRepository (PersistentStudentRepository con Cache-Aside), UserRepository
├── services/           # AttendanceService, AttendanceEventBus (Streams), CsvExportService, AppInfoService, ThemeService
├── middleware/         # AuthMiddleware (sesión persistente en Hive)
├── routes/             # AppRoutes (rutas nombradas con Bindings y AuthMiddleware)
└── modules/
    ├── access/         # Inicio de sesión persistente, usuarios demo y cierre de sesión
    ├── dashboard/      # Estadísticas en tiempo real, StreamBuilder de eventos, resumen por fecha e indicadores de almacenamiento
    ├── students/       # Catálogo, alta de estudiantes en SQLite, búsqueda, filtros persistentes y detalle sincronizado
    ├── attendance/     # Registro individual y grupal por fecha con confirmación
    ├── history/        # Historial filtrable por estudiante/fecha, pestaña de auditoría y exportación CSV
    ├── profile/        # Perfil ampliado del docente (nombre editable persistente + datos de sistema de solo lectura)
    ├── settings/       # Tema claro/oscuro persistente, TTL de caché, limpieza selectiva de caché y recarga desde SQLite
    └── app_info/       # Información real del paquete (package_info_plus), plataforma, sesión, caché y conteos SQLite
```

---

### Observables vs. Streams

| Mecanismo | Implementación en el proyecto | Cuándo se utiliza |
| :--- | :--- | :--- |
| **Observables (GetX)** | `RxBool`, `RxInt`, `RxDouble`, `RxString`, `RxList`, `RxMap`, `Rxn` + `Obx` en controladores (`AccessController`, `DashboardController`, `StudentsController`, `ThemeService`, etc.). | Estado síncrono actual de presentación: estadísticas del Dashboard, texto de búsqueda, filtros activos, indicadores `isLoading`/`hasError`, tema claro/oscuro y perfil editable. |
| **Streams (Dart)** | `AttendanceEventBus` con `StreamController<AttendanceChangeEvent>.broadcast()` y `StreamController<List<Student>>.broadcast()`, consumidos mediante `StreamBuilder` (en `DashboardView`) y `StreamSubscription` canceladas en `onClose()`. | Propagación de *eventos asíncronos en el tiempo* entre módulos desacoplados cuando cambia la asistencia o el listado de estudiantes, liberando recursos al cerrar cada controlador. |

---

### Almacenamiento local: SQLite, Hive y caché

### A. Esquema Relacional SQLite (`control_asistencia.db`, versión `2`, `PRAGMA foreign_keys = ON`)

- **`users`**: `id` (PK), `nombre`, `correo` (UNIQUE + índice), `rol`, `contrasena_hash` (PBKDF2-HMAC-SHA256 con sal aleatoria de 16 bytes y 10,000 iteraciones), `fecha_creacion`, `ultimo_acceso`.
- **`students`**: `id` (PK), `nombre`, `matricula` (UNIQUE + índice), `grupo`, `estado`.
- **`attendance`**: `id` (PK AUTOINCREMENT), `student_id` (FK -> `students.id` ON DELETE RESTRICT), `fecha` (`YYYY-MM-DD`), `estado`, `updated_at`, `UNIQUE(student_id, fecha)` + índices.
- **`attendance_audit`**: `id` (PK AUTOINCREMENT), `attendance_id` (FK -> `attendance.id` ON DELETE CASCADE), `estado_anterior`, `estado_nuevo`, `fecha_modificacion` + índice.

*Compatibilidad multiplataforma*: En Android y Windows/Dart VM se utiliza `SqliteAcademicDatabaseProvider` (`sqflite` / `sqflite_common_ffi`); en Chrome/Web (`kIsWeb`) se usa `WebAcademicDatabaseProvider` respaldado en IndexedDB vía Hive preservando el mismo contrato.

### B. Cajas Hive (`Hive.initFlutter('control_asistencia_hive')`)
- `ca_session_box`: sesión activa persistente (`TeacherSession`).
- `ca_preferences_box`: tema oscuro (`is_dark_mode`), TTL de caché (`cache_ttl_minutes`) y último filtro de asistencia (`last_attendance_filter`).
- `ca_cache_box`: caché de estudiantes, estadísticas, perfil público sin contraseña, fecha de última actualización y fuente de datos.

### C. Estrategia de Caché (Cache-Aside)
1. **Lectura**: Si la caché en Hive existe y no ha superado el TTL configurable (5 min por defecto), se devuelve desde Hive; si expiró o fue limpiada, se consulta SQLite y se regenera la caché.
2. **Escritura**: Toda modificación de asistencia o alta de estudiante se ejecuta en transacción SQLite (actualizando `attendance` + `attendance_audit`), invalida de inmediato la caché en Hive y refresca los datos desde SQLite para impedir estadísticas desactualizadas.
3. **Limpieza manual**: Desde **Configuración y Caché** es posible limpiar únicamente la caché de Hive sin eliminar estudiantes ni historial en SQLite.

---

### Flujo de autenticación local

> Nota: El inicio de sesión es local para fines académicos (sin backend/OAuth). Las contraseñas se derivan con sal aleatoria mediante **PBKDF2-HMAC-SHA256** (`lib/core/password_hasher.dart`) para no almacenar contraseñas en texto plano.

| Rol | Correo | Contraseña |
| :--- | :--- | :--- |
| Docente | `profesor@colegio.com` | `123456` |
| Coordinador Académico | `coordinador@colegio.com` | `admin123` |

Al cerrar sesión se elimina la sesión activa y el caché temporal de usuario, conservando estudiantes, historial de asistencia, auditoría y preferencias visuales.

---

### Exportación CSV

Disponible en el módulo **Historial y Auditoría** (`lib/services/csv_export_service.dart`):
- Columnas: `Nombre del estudiante,Matrícula,Fecha,Estado,Última modificación`.
- En Android/Windows guarda el archivo `asistencia_YYYY-MM-DD.csv` en documentos del dispositivo y copia el contenido al portapapeles; en Chrome/Web copia al portapapeles y muestra vista previa seleccionable.

---
