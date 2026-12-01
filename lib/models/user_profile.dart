/// Perfil persistente del usuario docente almacenado en SQLite (`users`).
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String role;
  final String passwordHash;
  final DateTime createdAt;
  final DateTime? lastAccessAt;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.passwordHash,
    required this.createdAt,
    this.lastAccessAt,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? role,
    String? passwordHash,
    DateTime? lastAccessAt,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt,
      lastAccessAt: lastAccessAt ?? this.lastAccessAt,
    );
  }

  /// Mapa seguro sin contraseña para caché en Hive.
  Map<String, dynamic> toPublicCacheMap() => <String, dynamic>{
        'id': id,
        'nombre': name,
        'correo': email,
        'rol': role,
        'fecha_creacion': createdAt.toIso8601String(),
        'ultimo_acceso': lastAccessAt?.toIso8601String(),
      };

  /// Mapa completo para persistencia en SQLite (`users`).
  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'nombre': name,
        'correo': email,
        'rol': role,
        'contrasena_hash': passwordHash,
        'fecha_creacion': createdAt.toIso8601String(),
        'ultimo_acceso': lastAccessAt?.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<dynamic, dynamic> map) {
    return UserProfile(
      id: map['id'].toString(),
      name: (map['nombre'] ?? map['name']).toString(),
      email: (map['correo'] ?? map['email']).toString(),
      role: (map['rol'] ?? map['role'] ?? 'Docente').toString(),
      passwordHash: (map['contrasena_hash'] ?? '').toString(),
      createdAt: DateTime.parse(
        (map['fecha_creacion'] ?? DateTime.now().toIso8601String()).toString(),
      ),
      lastAccessAt: map['ultimo_acceso'] != null
          ? DateTime.tryParse(map['ultimo_acceso'].toString())
          : null,
    );
  }
}
