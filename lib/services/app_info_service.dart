import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/storage_constants.dart';
import 'attendance_service.dart';

/// Instantánea real de información de la aplicación y estado del almacenamiento.
class AppInfoSnapshot {
  final String appName;
  final String version;
  final String buildNumber;
  final String platform;
  final DateTime? sessionStartedAt;
  final String databaseEngine;
  final bool cacheIsValid;
  final DateTime? cacheUpdatedAt;
  final int cacheTtlMinutes;
  final int totalStudents;
  final int totalAttendanceRecords;

  const AppInfoSnapshot({
    required this.appName,
    required this.version,
    required this.buildNumber,
    required this.platform,
    required this.sessionStartedAt,
    required this.databaseEngine,
    required this.cacheIsValid,
    required this.cacheUpdatedAt,
    required this.cacheTtlMinutes,
    required this.totalStudents,
    required this.totalAttendanceRecords,
  });
}

/// Servicio que obtiene metadatos reales del paquete con `package_info_plus`
/// y estadísticas actuales de SQLite y Hive.
class AppInfoService {
  final AttendanceService _attendanceService;

  AppInfoService({required AttendanceService attendanceService})
      : _attendanceService = attendanceService;

  String _detectPlatform() {
    if (kIsWeb) return 'Web (Chrome / Navegador)';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }

  Future<AppInfoSnapshot> loadSnapshot() async {
    String appName = StorageConstants.appName;
    String version = '1.0.0';
    String buildNumber = '1';

    try {
      final info = await PackageInfo.fromPlatform();
      if (info.appName.trim().isNotEmpty) appName = info.appName;
      if (info.version.trim().isNotEmpty) version = info.version;
      if (info.buildNumber.trim().isNotEmpty) buildNumber = info.buildNumber;
    } catch (_) {
      // En entornos de pruebas unitarias sin canal nativo se conservan los datos de pubspec.yaml.
    }

    final cache = _attendanceService.getCacheStatus();
    final studentCount = await _attendanceService.countStudents();
    final attendanceCount = await _attendanceService.countAttendanceRecords();

    return AppInfoSnapshot(
      appName: appName,
      version: version,
      buildNumber: buildNumber,
      platform: _detectPlatform(),
      sessionStartedAt: _attendanceService.currentSession?.startedAt,
      databaseEngine: cache.databaseEngine,
      cacheIsValid: cache.isValid,
      cacheUpdatedAt: cache.lastUpdatedAt,
      cacheTtlMinutes: cache.ttlMinutes,
      totalStudents: studentCount,
      totalAttendanceRecords: attendanceCount,
    );
  }
}
