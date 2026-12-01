import 'user_profile.dart';

/// Modelo de dominio enriquecido para la sesión persistente del docente.
class TeacherSession {
  final String userId;
  final String email;
  final String teacherName;
  final String role;
  final DateTime startedAt;
  final DateTime createdAt;
  final DateTime lastAccessAt;
  final bool isAuthenticated;

  TeacherSession({
    required this.userId,
    required this.email,
    required this.teacherName,
    this.role = 'Docente',
    DateTime? startedAt,
    DateTime? createdAt,
    DateTime? lastAccessAt,
    this.isAuthenticated = true,
  })  : startedAt = startedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now(),
        lastAccessAt = lastAccessAt ?? DateTime.now();

  /// Crea una sesión a partir de un [UserProfile] autenticado.
  factory TeacherSession.fromUserProfile(
    UserProfile user, {
    DateTime? startedAt,
  }) {
    final now = startedAt ?? DateTime.now();
    return TeacherSession(
      userId: user.id,
      email: user.email,
      teacherName: user.name,
      role: user.role,
      startedAt: now,
      createdAt: user.createdAt,
      lastAccessAt: user.lastAccessAt ?? now,
      isAuthenticated: true,
    );
  }

  /// Valida el formato de las credenciales de acceso.
  factory TeacherSession.authenticate({
    required String email,
    required String password,
    String? customName,
    String userId = 'usr_docente_01',
    String role = 'Docente',
  }) {
    final normalizedEmail = email.trim();
    final normalizedPassword = password.trim();

    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      throw const FormatException('Por favor, ingresa correo y contraseña');
    }

    if (!isValidEmail(normalizedEmail)) {
      throw const FormatException(
        'El formato del correo electrónico no es válido',
      );
    }

    final resolvedName = (customName != null && customName.trim().isNotEmpty)
        ? customName.trim()
        : deriveTeacherName(normalizedEmail);

    final now = DateTime.now();
    return TeacherSession(
      userId: userId,
      email: normalizedEmail,
      teacherName: resolvedName,
      role: role,
      startedAt: now,
      createdAt: now,
      lastAccessAt: now,
      isAuthenticated: true,
    );
  }

  static bool isValidEmail(String email) {
    final trimmed = email.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex == trimmed.length - 1) {
      return false;
    }
    final domainPart = trimmed.substring(atIndex + 1);
    return domainPart.contains('.') && !domainPart.endsWith('.');
  }

  static String deriveTeacherName(String email) {
    final localPart = email.split('@').first.trim();
    if (localPart.isEmpty) return 'Docente Titular';
    if (localPart.toLowerCase() == 'profesor') {
      return 'Prof. Titular Académico';
    }
    final parts = localPart
        .split(RegExp(r'[._\-]+'))
        .where((segment) => segment.isNotEmpty)
        .map(
          (segment) =>
              segment[0].toUpperCase() + segment.substring(1).toLowerCase(),
        )
        .toList();

    return parts.isEmpty ? 'Docente Titular' : 'Prof. ${parts.join(' ')}';
  }

  TeacherSession copyWith({
    String? teacherName,
    DateTime? lastAccessAt,
  }) {
    return TeacherSession(
      userId: userId,
      email: email,
      teacherName: teacherName ?? this.teacherName,
      role: role,
      startedAt: startedAt,
      createdAt: createdAt,
      lastAccessAt: lastAccessAt ?? this.lastAccessAt,
      isAuthenticated: isAuthenticated,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'userId': userId,
        'email': email,
        'teacherName': teacherName,
        'role': role,
        'startedAt': startedAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'lastAccessAt': lastAccessAt.toIso8601String(),
        'isAuthenticated': isAuthenticated,
      };

  factory TeacherSession.fromMap(Map<dynamic, dynamic> map) {
    return TeacherSession(
      userId: (map['userId'] ?? 'usr_docente_01').toString(),
      email: map['email'].toString(),
      teacherName: map['teacherName'].toString(),
      role: (map['role'] ?? 'Docente').toString(),
      startedAt: DateTime.parse(
        (map['startedAt'] ?? DateTime.now().toIso8601String()).toString(),
      ),
      createdAt: DateTime.parse(
        (map['createdAt'] ?? DateTime.now().toIso8601String()).toString(),
      ),
      lastAccessAt: DateTime.parse(
        (map['lastAccessAt'] ?? DateTime.now().toIso8601String()).toString(),
      ),
      isAuthenticated: map['isAuthenticated'] as bool? ?? true,
    );
  }

  String get displayHeader => 'Docente: $email';
  String get sessionStatusLabel =>
      isAuthenticated ? 'Sesión activa' : 'Sesión cerrada';
}
